#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Word {
    pub time_ms: i64,
    pub text: String,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Line {
    pub time_ms: i64,
    pub duration_ms: i64,
    pub text: String,
    pub words: Option<Vec<Word>>,
}

const LEADING_BLANK_THRESHOLD_MS: i64 = 300;
const LAST_LINE_DURATION_MS: i64 = 5000;

const NEWLINES: [char; 7] = [
    '\n', '\u{0B}', '\u{0C}', '\r', '\u{85}', '\u{2028}', '\u{2029}',
];

fn is_horizontal_whitespace(c: char) -> bool {
    matches!(
        c,
        '\t' | ' ' | '\u{A0}' | '\u{1680}' | '\u{2000}'
            ..='\u{200A}' | '\u{202F}' | '\u{205F}' | '\u{3000}'
    )
}

struct Tag {
    start: usize,
    end: usize,
    time_ms: i64,
}

struct Metadata<'a> {
    start: usize,
    end: usize,
    key: &'a str,
    value: &'a str,
}

fn digits_end(bytes: &[u8], from: usize) -> usize {
    let mut index = from;
    while index < bytes.len() && bytes[index].is_ascii_digit() {
        index += 1;
    }
    index
}

fn parse_number(digits: &str) -> i64 {
    digits.parse::<i64>().unwrap_or(0)
}

fn fraction_to_ms(digits: &str) -> i64 {
    let mut padded: String = digits.chars().take(3).collect();
    while padded.len() < 3 {
        padded.push('0');
    }
    parse_number(&padded)
}

fn match_time_tag(text: &str, start: usize, open: u8, close: u8) -> Option<Tag> {
    let bytes = text.as_bytes();
    if bytes.get(start) != Some(&open) {
        return None;
    }
    let minutes_start = start + 1;
    let minutes_end = digits_end(bytes, minutes_start);
    if minutes_end - minutes_start < 2 || bytes.get(minutes_end) != Some(&b':') {
        return None;
    }
    let seconds_start = minutes_end + 1;
    let seconds_end = digits_end(bytes, seconds_start);
    if seconds_end - seconds_start != 2 || bytes.get(seconds_end) != Some(&b'.') {
        return None;
    }
    let fraction_start = seconds_end + 1;
    let fraction_end = digits_end(bytes, fraction_start);
    let fraction_len = fraction_end - fraction_start;
    if !(2..=3).contains(&fraction_len) || bytes.get(fraction_end) != Some(&close) {
        return None;
    }
    let minutes = parse_number(&text[minutes_start..minutes_end]);
    let seconds = parse_number(&text[seconds_start..seconds_end]);
    let fraction = fraction_to_ms(&text[fraction_start..fraction_end]);
    let time_ms = minutes
        .saturating_mul(60_000)
        .saturating_add(seconds.saturating_mul(1000))
        .saturating_add(fraction);
    Some(Tag {
        start,
        end: fraction_end + 1,
        time_ms,
    })
}

fn find_time_tags(line: &str) -> Vec<Tag> {
    let bytes = line.as_bytes();
    let mut tags = Vec::new();
    let mut index = 0;
    while index < bytes.len() {
        if bytes[index] == b'['
            && let Some(tag) = match_time_tag(line, index, b'[', b']')
        {
            index = tag.end;
            tags.push(tag);
            continue;
        }
        index += 1;
    }
    tags
}

fn first_metadata(line: &str) -> Option<Metadata<'_>> {
    let bytes = line.as_bytes();
    for start in 0..bytes.len() {
        if bytes[start] != b'[' {
            continue;
        }
        let key_start = start + 1;
        let mut key_end = key_start;
        while key_end < bytes.len() && bytes[key_end].is_ascii_lowercase() {
            key_end += 1;
        }
        if key_end == key_start || bytes.get(key_end) != Some(&b':') {
            continue;
        }
        let value_start = key_end + 1;
        let Some(value_len) = bytes[value_start..].iter().position(|&b| b == b']') else {
            continue;
        };
        if value_len == 0 {
            continue;
        }
        let value_end = value_start + value_len;
        return Some(Metadata {
            start,
            end: value_end + 1,
            key: &line[key_start..key_end],
            value: &line[value_start..value_end],
        });
    }
    None
}

fn remove_tags(line: &str, tags: &[Tag]) -> String {
    let mut text = String::with_capacity(line.len());
    let mut copied = 0;
    for tag in tags {
        text.push_str(&line[copied..tag.start]);
        copied = tag.end;
    }
    text.push_str(&line[copied..]);
    text
}

fn extract_words(text: &str) -> Option<(Vec<Word>, String)> {
    let bytes = text.as_bytes();
    let mut words = Vec::new();
    let mut plain = String::with_capacity(text.len());
    let mut copied = 0;
    let mut index = 0;
    while index < bytes.len() {
        if bytes[index] == b'<'
            && let Some(tag) = match_time_tag(text, index, b'<', b'>')
        {
            let word_end = bytes[tag.end..]
                .iter()
                .position(|&b| b == b'<')
                .map_or(bytes.len(), |offset| tag.end + offset);
            if word_end > tag.end {
                let word = &text[tag.end..word_end];
                plain.push_str(&text[copied..index]);
                plain.push_str(word);
                words.push(Word {
                    time_ms: tag.time_ms,
                    text: word.to_string(),
                });
                copied = word_end;
                index = word_end;
                continue;
            }
        }
        index += 1;
    }
    if words.is_empty() {
        return None;
    }
    plain.push_str(&text[copied..]);
    Some((words, plain))
}

pub fn parse(raw: &str) -> Option<Vec<Line>> {
    let mut parsed: Vec<Line> = Vec::new();
    let mut offset_ms: i64 = 0;

    for line in raw.split(|c| NEWLINES.contains(&c)) {
        if let Some(metadata) = first_metadata(line) {
            if metadata.key == "offset"
                && let Ok(value) = metadata
                    .value
                    .trim_matches(is_horizontal_whitespace)
                    .parse::<i64>()
            {
                offset_ms = value;
            }
            if metadata.start == 0 && line[metadata.end..].chars().all(char::is_whitespace) {
                continue;
            }
        }

        let tags = find_time_tags(line);
        if tags.is_empty() {
            continue;
        }

        let mut text = remove_tags(line, &tags);
        let words = match extract_words(&text) {
            Some((words, plain)) => {
                text = plain;
                Some(words)
            }
            None => None,
        };
        let text = text.trim_matches(is_horizontal_whitespace).to_string();

        for tag in &tags {
            parsed.push(Line {
                time_ms: tag.time_ms.saturating_sub(offset_ms).max(0),
                duration_ms: 0,
                text: text.clone(),
                words: words.clone(),
            });
        }
    }

    if parsed.is_empty() {
        return None;
    }

    parsed.sort_by_key(|line| line.time_ms);

    let mut lines = Vec::with_capacity(parsed.len() + 1);
    let first_time = parsed[0].time_ms;
    if first_time > LEADING_BLANK_THRESHOLD_MS {
        lines.push(Line {
            time_ms: 0,
            duration_ms: first_time,
            text: String::new(),
            words: None,
        });
    }

    let next_times: Vec<Option<i64>> = (0..parsed.len())
        .map(|index| parsed.get(index + 1).map(|next| next.time_ms))
        .collect();
    for (mut line, next_time) in parsed.into_iter().zip(next_times) {
        line.duration_ms = match next_time {
            Some(next) => next.saturating_sub(line.time_ms),
            None => LAST_LINE_DURATION_MS,
        };
        lines.push(line);
    }

    Some(lines)
}

fn push_count(out: &mut Vec<u8>, count: usize) {
    out.extend_from_slice(&(count as u64).to_le_bytes());
}

fn push_string(out: &mut Vec<u8>, text: &str) {
    push_count(out, text.len());
    out.extend_from_slice(text.as_bytes());
}

pub fn encode(lines: &[Line]) -> Vec<u8> {
    let mut out = Vec::new();
    push_count(&mut out, lines.len());
    for line in lines {
        out.extend_from_slice(&line.time_ms.to_le_bytes());
        out.extend_from_slice(&line.duration_ms.to_le_bytes());
        push_string(&mut out, &line.text);
        match &line.words {
            None => out.push(0),
            Some(words) => {
                out.push(1);
                push_count(&mut out, words.len());
                for word in words {
                    out.extend_from_slice(&word.time_ms.to_le_bytes());
                    push_string(&mut out, &word.text);
                }
            }
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn word(time_ms: i64, text: &str) -> Word {
        Word {
            time_ms,
            text: text.to_string(),
        }
    }

    #[test]
    fn parses_basic_lrc() {
        let lines = parse("[00:12.00]Line 1\n[00:15.30]Line 2").unwrap();
        assert_eq!(lines.len(), 3);
        assert_eq!((lines[0].time_ms, lines[0].duration_ms), (0, 12000));
        assert_eq!(
            (
                lines[1].time_ms,
                lines[1].duration_ms,
                lines[1].text.as_str()
            ),
            (12000, 3300, "Line 1")
        );
        assert_eq!(
            (
                lines[2].time_ms,
                lines[2].duration_ms,
                lines[2].text.as_str()
            ),
            (15300, 5000, "Line 2")
        );
    }

    #[test]
    fn applies_offset_and_multiple_timestamps() {
        let lines = parse("[offset:500]\n[00:10.00][00:20.00]Chorus").unwrap();
        let times: Vec<i64> = lines.iter().map(|line| line.time_ms).collect();
        assert_eq!(times, vec![0, 9500, 19500]);
        assert!(lines[1..].iter().all(|line| line.text == "Chorus"));
    }

    #[test]
    fn parses_word_level_timing() {
        let lines = parse("[00:00.12]<00:00.12>Hello <00:00.45>world").unwrap();
        let line = &lines[0];
        assert_eq!(line.time_ms, 120);
        assert_eq!(line.text, "Hello world");
        assert_eq!(
            line.words,
            Some(vec![word(120, "Hello "), word(450, "world")])
        );
    }

    #[test]
    fn parses_three_digit_milliseconds() {
        let lines = parse("[00:01.234]Line").unwrap();
        assert_eq!(lines[0].time_ms, 0);
        assert_eq!(lines[1].time_ms, 1234);
    }

    #[test]
    fn clamps_negative_offset_timestamps_to_zero() {
        let lines = parse("[offset:500]\n[00:00.10]Early").unwrap();
        assert_eq!(lines[0].time_ms, 0);
        assert_eq!(lines[0].text, "Early");
    }

    #[test]
    fn returns_none_for_metadata_only() {
        assert_eq!(parse("[ar:Artist]\n[ti:Title]"), None);
        assert_eq!(parse(""), None);
    }

    #[test]
    fn inserts_leading_blank_only_after_threshold() {
        let no_blank = parse("[00:00.30]No blank").unwrap();
        assert_eq!(no_blank.len(), 1);
        assert_eq!(no_blank[0].text, "No blank");

        let blank = parse("[00:00.31]Blank").unwrap();
        assert_eq!(blank.len(), 2);
        assert!(blank[0].text.is_empty());
        assert_eq!(blank[1].text, "Blank");
    }

    #[test]
    fn offset_only_applies_to_following_lines() {
        let lines = parse("[00:01.00]Before\n[offset:500]\n[00:02.00]After").unwrap();
        let summary: Vec<(i64, &str)> = lines
            .iter()
            .map(|line| (line.time_ms, line.text.as_str()))
            .collect();
        assert_eq!(summary, vec![(0, ""), (1000, "Before"), (1500, "After")]);
    }

    #[test]
    fn splits_windows_and_unicode_line_endings() {
        let lines = parse("[00:00.10]One\r\n[00:00.20]Two\u{2028}[00:00.30]Three").unwrap();
        let texts: Vec<&str> = lines.iter().map(|line| line.text.as_str()).collect();
        assert_eq!(texts, vec!["One", "Two", "Three"]);
    }

    #[test]
    fn rejects_malformed_time_tags() {
        assert_eq!(parse("[0:01.00]Short minutes"), None);
        assert_eq!(parse("[00:1.00]Short seconds"), None);
        assert_eq!(parse("[00:01.1234]Long fraction"), None);
        assert_eq!(parse("[00:01.0]Short fraction"), None);
    }

    #[test]
    fn keeps_metadata_that_shares_a_line_with_lyrics() {
        let lines = parse("[ar:Artist][00:01.00]Text").unwrap();
        assert_eq!(lines.last().unwrap().text, "[ar:Artist]Text");
    }

    #[test]
    fn ignores_word_tags_without_words() {
        let lines = parse("[00:00.10]<00:00.10><00:00.20>Word").unwrap();
        assert_eq!(lines[0].text, "<00:00.10>Word");
        assert_eq!(lines[0].words, Some(vec![word(200, "Word")]));
    }

    #[test]
    fn survives_huge_numbers_without_overflowing() {
        let lines = parse("[offset:-9223372036854775808]\n[99999999:00.00]Huge").unwrap();
        assert_eq!(lines.last().unwrap().text, "Huge");
        assert_eq!(lines.last().unwrap().time_ms, i64::MAX);

        let overflowing_minutes = parse("[99999999999999999999:00.00]Zero").unwrap();
        assert_eq!(overflowing_minutes[0].time_ms, 0);
    }

    #[test]
    fn encodes_lines_with_and_without_words() {
        let lines = vec![
            Line {
                time_ms: 0,
                duration_ms: 10,
                text: String::new(),
                words: None,
            },
            Line {
                time_ms: 10,
                duration_ms: 5000,
                text: "Hi".to_string(),
                words: Some(vec![word(10, "Hi")]),
            },
        ];
        let encoded = encode(&lines);
        assert_eq!(&encoded[..8], &2_u64.to_le_bytes());
        assert_eq!(
            encoded.len(),
            8 + (8 + 8 + 8 + 1) + (8 + 8 + 8 + 2 + 1 + 8 + 8 + 8 + 2)
        );
    }
}

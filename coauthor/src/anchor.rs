//! The resolution ladder: where a thread's anchor text is in the document now.
//!
//! 1. the text at the stored lines matches the anchor text → anchored;
//! 2. the exact anchor text is found elsewhere → anchored there, or, with
//!    several matches, the nearest one, marked drifted;
//! 3. (fuzzy matching: not implemented, off by design);
//! 4. nothing → orphaned, keeping the last-known lines.
//!
//! A thread on characters walks the same ladder with its whole lines, which tell
//! apart the many places a short selection occurs. If those lines were edited, the
//! selection is looked for in the stored lines only: found once → drifted.

use crate::format::Thread;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum State {
    Anchored,
    Drifted,
    Orphaned,
}

impl State {
    pub fn as_str(self) -> &'static str {
        match self {
            State::Anchored => "anchored",
            State::Drifted => "drifted",
            State::Orphaned => "orphaned",
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Resolved {
    /// Where the anchor is now; the last-known lines when orphaned.
    pub lines: (u32, u32),
    pub cols: Option<(u32, u32)>,
    pub state: State,
}

/// Splits document text into lines; a final newline does not start a line.
pub fn document_lines(text: &str) -> Vec<String> {
    let text = text.strip_suffix('\n').unwrap_or(text);
    if text.is_empty() {
        return Vec::new();
    }
    crate::format::split_lines(text)
}

fn matches_at(doc: &[String], anchor: &[String], start: usize) -> bool {
    doc.get(start..start + anchor.len()).is_some_and(|window| window == anchor)
}

/// The one place `text` occurs in `lines`: its first and last line (0-based) and
/// its columns. `None` when it is missing or occurs more than once.
pub fn locate(lines: &[String], text: &str) -> Option<((usize, usize), (u32, u32))> {
    if text.is_empty() {
        return None;
    }
    let joined = lines.join("\n");
    let mut starts = joined.char_indices().map(|(at, _)| at).filter(|&at| joined[at..].starts_with(text));
    let start = starts.next()?;
    if starts.next().is_some() {
        return None;
    }
    let position = |at: usize| {
        let before = &joined[..at];
        (before.matches('\n').count(), (at - before.rfind('\n').map_or(0, |newline| newline + 1)) as u32)
    };
    let ((first, a), (last, b)) = (position(start), position(start + text.len()));
    Some(((first, last), (a + 1, b)))
}

/// The selection of a thread whose lines changed, if it is still in them.
fn selection_in_place(doc: &[String], thread: &Thread) -> Option<(u32, u32)> {
    thread.cols?;
    let window = doc.get(thread.lines.0 as usize - 1..thread.lines.1 as usize)?;
    locate(window, &thread.quote().join("\n")).map(|(_, cols)| cols)
}

pub fn resolve(doc: &[String], thread: &Thread) -> Resolved {
    let anchor = &thread.anchor;
    let stored = thread.lines;
    // A previously drifted anchor stays drifted until accepted.
    let cols = thread.cols;
    let found = |lines| Resolved { lines, cols, state: if thread.drifted { State::Drifted } else { State::Anchored } };
    let len = anchor.len();
    if len == 0 || len > doc.len() {
        return Resolved { lines: stored, cols, state: State::Orphaned };
    }
    let stored_start = stored.0 as usize - 1;
    if stored.1 - stored.0 + 1 == len as u32 && matches_at(doc, anchor, stored_start) {
        return found(stored);
    }
    let starts: Vec<usize> = (0..=doc.len() - len).filter(|&start| matches_at(doc, anchor, start)).collect();
    let lines_at = |start: usize| (start as u32 + 1, (start + len) as u32);
    match starts.as_slice() {
        [] => match selection_in_place(doc, thread) {
            Some(cols) => Resolved { lines: stored, cols: Some(cols), state: State::Drifted },
            None => Resolved { lines: stored, cols, state: State::Orphaned },
        },
        [start] => found(lines_at(*start)),
        _ => {
            // Nearest to the stored start; the earlier one on a tie.
            let nearest = *starts.iter().min_by_key(|&&start| start.abs_diff(stored_start)).expect("not empty");
            Resolved { lines: lines_at(nearest), cols, state: State::Drifted }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn doc(text: &str) -> Vec<String> {
        document_lines(text)
    }

    fn thread(lines: (u32, u32), anchor: &[&str]) -> Thread {
        Thread {
            id: 1,
            lines,
            cols: None,
            drifted: false,
            resolved: false,
            anchor: anchor.iter().map(|line| line.to_string()).collect(),
            was: None,
            messages: Vec::new(),
        }
    }

    #[test]
    fn document_lines_ignore_the_final_newline() {
        assert_eq!(doc("a\nb\n"), vec!["a", "b"]);
        assert_eq!(doc("a\r\nb"), vec!["a", "b"]);
        assert_eq!(doc("a\n\n"), vec!["a", ""]);
        assert!(doc("").is_empty());
    }

    #[test]
    fn anchored_at_the_stored_lines() {
        let resolved = resolve(&doc("one\ntwo\nthree\n"), &thread((2, 3), &["two", "three"]));
        assert_eq!(resolved, Resolved { lines: (2, 3), cols: None, state: State::Anchored });
    }

    #[test]
    fn moved_when_the_text_is_found_once_elsewhere() {
        let resolved = resolve(&doc("new\nlines\none\ntwo\n"), &thread((1, 2), &["one", "two"]));
        assert_eq!(resolved, Resolved { lines: (3, 4), cols: None, state: State::Anchored });
    }

    #[test]
    fn drifted_to_the_nearest_of_several_matches() {
        let text = "x\nsame\nx\nx\nx\nx\nsame\nx\n";
        let resolved = resolve(&doc(text), &thread((6, 6), &["same"]));
        assert_eq!(resolved, Resolved { lines: (7, 7), cols: None, state: State::Drifted });
        let resolved = resolve(&doc(text), &thread((3, 3), &["same"]));
        assert_eq!(resolved, Resolved { lines: (2, 2), cols: None, state: State::Drifted });
        // A tie goes to the earlier match.
        let resolved = resolve(&doc("same\nx\nsame\n"), &thread((2, 2), &["same"]));
        assert_eq!(resolved, Resolved { lines: (1, 1), cols: None, state: State::Drifted });
    }

    #[test]
    fn orphaned_keeps_the_last_known_lines() {
        let resolved = resolve(&doc("rewritten\ncompletely\n"), &thread((2, 2), &["gone"]));
        assert_eq!(resolved, Resolved { lines: (2, 2), cols: None, state: State::Orphaned });
        // Past the end of a shortened document.
        let resolved = resolve(&doc("a\n"), &thread((5, 6), &["x", "y"]));
        assert_eq!(resolved.state, State::Orphaned);
    }

    #[test]
    fn a_stored_drift_stays_until_accepted() {
        let mut drifted = thread((1, 1), &["a"]);
        drifted.drifted = true;
        assert_eq!(resolve(&doc("a\nb\n"), &drifted).state, State::Drifted);
        assert_eq!(resolve(&doc("b\nc\n"), &drifted).state, State::Orphaned);
    }

    #[test]
    fn characters_follow_their_whole_lines() {
        let mut chars = thread((1, 1), &["takes two weeks"]);
        chars.cols = Some((7, 9));
        // "two" is everywhere, but its line is not.
        let resolved = resolve(&doc("two\ntwo two\ntakes two weeks\n"), &chars);
        assert_eq!(resolved, Resolved { lines: (3, 3), cols: Some((7, 9)), state: State::Anchored });
    }

    #[test]
    fn characters_drift_within_an_edited_line_only() {
        let mut chars = thread((2, 2), &["takes two weeks"]);
        chars.cols = Some((7, 9));
        let resolved = resolve(&doc("a\nit takes two months\n"), &chars);
        assert_eq!(resolved, Resolved { lines: (2, 2), cols: Some((10, 12)), state: State::Drifted });
        // Twice in the line, or only elsewhere: a guess would misattach the thread.
        assert_eq!(resolve(&doc("a\ntwo or two\n"), &chars).state, State::Orphaned);
        assert_eq!(resolve(&doc("two\nthree weeks\n"), &chars).state, State::Orphaned);
        // Across a line break.
        let mut across = thread((1, 2), &["one two", "three four"]);
        across.cols = Some((5, 5));
        let resolved = resolve(&doc("1 two\nthree 4\n"), &across);
        assert_eq!(resolved, Resolved { lines: (1, 2), cols: Some((3, 5)), state: State::Drifted });
    }

    #[test]
    fn locating_text() {
        let lines = doc("a b\né c\nb\n");
        assert_eq!(locate(&lines, "c"), Some(((1, 1), (4, 4))));
        assert_eq!(locate(&lines, "é c\nb"), Some(((1, 2), (1, 1))));
        assert_eq!(locate(&lines, "b"), None);
        assert_eq!(locate(&lines, "x"), None);
        assert_eq!(locate(&lines, ""), None);
        assert_eq!(locate(&doc("aaa"), "aa"), None, "overlapping matches are ambiguous");
    }

    #[test]
    fn matching_is_exact() {
        assert_eq!(resolve(&doc("two \n"), &thread((1, 1), &["two"])).state, State::Orphaned);
    }
}

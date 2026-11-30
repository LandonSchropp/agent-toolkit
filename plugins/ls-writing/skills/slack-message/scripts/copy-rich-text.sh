#!/usr/bin/env bash

set -euo pipefail

function print_help() {
  echo "Usage: copy-rich-text.sh [options]"
  echo
  echo "Puts an HTML file on the macOS clipboard as rich text, HTML and plain text at once."
  echo
  echo "Options:"
  echo
  echo "  --file <path>    The HTML file to copy."
  echo "  --help           Show this help message and exit."
}

# Parse arguments
file=""

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --file)
    file="$2"
    shift 2
    ;;
  *)
    echo "Error: The option $1 is invalid." >&2
    echo >&2
    print_help >&2
    exit 1
    ;;
  esac
done

# Validate required arguments
if [[ -z "$file" ]]; then
  echo "Error: The --file flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

if [[ ! -f "$file" ]]; then
  echo "Error: The file $file doesn't exist." >&2
  exit 1
fi

# shellcheck disable=SC2016
osascript -l JavaScript -e '
ObjC.import("AppKit");

function run(argv) {
  const html = $.NSString.stringWithContentsOfFileEncodingError(argv[0], $.NSUTF8StringEncoding, null);
  const data = $("<meta charset=\"utf-8\">" + ObjC.unwrap(html)).dataUsingEncoding($.NSUTF8StringEncoding);
  const options = $({ [ObjC.unwrap($.NSDocumentTypeDocumentAttribute)]: $.NSHTMLTextDocumentType });
  const attributedString = $.NSAttributedString.alloc.initWithDataOptionsDocumentAttributesError(data, options, null, null);

  const range = $.NSMakeRange(0, attributedString.length);
  const rtf = attributedString.RTFFromRangeDocumentAttributes(range, $({}));

  const pasteboard = $.NSPasteboard.generalPasteboard;
  pasteboard.clearContents;
  pasteboard.setDataForType(rtf, $.NSPasteboardTypeRTF);
  pasteboard.setStringForType(html, $.NSPasteboardTypeHTML);
  pasteboard.setStringForType(attributedString.string, $.NSPasteboardTypeString);
}
' "$file"

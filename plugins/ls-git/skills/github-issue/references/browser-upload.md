# Browser Upload

GitHub's API has no upload endpoint, and `gh --attach` needs push access and doesn't cover discussions. Upload through the comment box in the user's Chrome instead. Use the `ls-browser:browser` skill, and open the new issue or discussion in a new tab.

1. **Capture the file input:** The comment box's "Paste, drop, or click to add files" button creates a hidden file input and opens the native file picker, which you can't operate. Click the button from page JavaScript with the picker suppressed:

   ```js
   const originalClick = HTMLInputElement.prototype.click;
   HTMLInputElement.prototype.click = function () {
     if (this.type !== "file") return originalClick.call(this);
     this.id ||= "screenshot-upload";
     if (!this.isConnected) document.body.append(this);
   };
   try {
     [...document.querySelectorAll("button")]
       .find((button) => /add files/i.test(button.textContent + button.ariaLabel))
       .click();
   } finally {
     HTMLInputElement.prototype.click = originalClick;
   }
   ```

2. **Upload the files:** Find the input's ref with the `find` tool, then pass the screenshots' absolute paths to the `file_upload` tool in placeholder order.
3. **Copy the tags:** Wait until the comment textarea holds one `<img … src="https://github.com/user-attachments/assets/…" />` tag per file, then copy them from its value.
4. **Clear the comment box:** Click the textarea, press cmd+a, then Delete. Leave the comment unposted.
5. **Edit the body:** Read the live body with `gh <issue|discussion> view <number> --repo <owner>/<repo> --json body --jq .body`, because the user may already have edited it on GitHub. Replace each `<!-- TODO: Add screenshot. -->` placeholder, in order, with its screenshot's tag, and set the tag's `alt` to that screenshot's alt text. Check that no tag ends up inside an HTML comment the user added, where it won't render. Save the result with `gh <issue|discussion> edit <number> --repo <owner>/<repo> --body-file <body>`.
6. **Confirm:** Reload the page, check that every image loads, then close the tab.

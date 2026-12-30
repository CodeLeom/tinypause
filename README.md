<img src="Assets/TinyPause.png" width="112" alt="TinyPause app icon">

# TinyPause

My daughter loves tapping the keyboard while watching YouTube. TinyPause lets the video keep playing while it filters keyboard, mouse and trackpad input across macOS.

**macOS 12+ · Intel and Apple silicon · Objective-C**

<table>
  <tr>
    <td align="center" valign="middle">
      <a href="https://www.producthunt.com/products/tinypause?embed=true&amp;utm_source=embed&amp;utm_medium=post_embed"><img alt="TinyPause" src="https://ph-files.imgix.net/3b75d636-aa1a-444b-a617-4c4f752617d3.png?auto=compress,format&amp;codec=mozjpeg&amp;cs=strip&amp;fit=crop&amp;h=80&amp;w=80" width="64" height="64"></a>
    </td>
    <td valign="middle">
      <strong>TinyPause</strong><br>
      Lock your Mac's keyboard without interrupting the fun.<br>
      <a href="https://www.producthunt.com/products/tinypause?embed=true&amp;utm_source=embed&amp;utm_medium=post_embed"><strong>Check it out on Product Hunt →</strong></a>
    </td>
  </tr>
</table>

Try the 15-second test before using the untimed lock. TinyPause needs Accessibility access. It filters input locally without saving typed text or sending events over the network. Touch Bar protection is partial.

## Build and install on your Mac

TinyPause is distributed as source code. You need Apple's Command Line Tools or Xcode. No paid developer membership, signing certificate or administrator privileges are needed to run the build script.

1. On GitHub, select **Code → Download ZIP** and extract it, or clone the repository with Git.
2. In Terminal, type `cd ` with a trailing space, drag the extracted or cloned folder into Terminal and press Enter.
3. Review `Install.command`, then run it from that folder.

```bash
bash Install.command
```

If the script prompts you to install Apple's Command Line Tools, finish that installation and run the command again.

The script runs the lock tests, compiles for your Mac, applies a local ad hoc signature, verifies it and opens `~/Applications/TinyPause.app`. Nothing is submitted to Apple. If you previously used a package, quit and move the old copy from `/Applications` to the Bin first to avoid running two copies.

## Updates

From a clean Git checkout, run `git pull --ff-only && bash Install.command`. If you used Download ZIP, extract a fresh copy and run the install command from the new folder.

The installer asks a running TinyPause to quit and backs up the previous app before upgrading. The new app opens a control window. Click the Dock icon to bring it back. Closing the window leaves the app running. Look for TP in the menu bar when unlocked. If permission fails after an upgrade, remove the old Accessibility entry and add the new app from ~/Applications.

## Enable and disable

Press Control + Option + Command + L anywhere or select **Lock until I unlock** to lock without a timer. Press the same combination again to disable immediately. Tap L briefly, then release the modifiers. The shortcut uses the physical L key on a US keyboard. If the menu reports a shortcut conflict, enable with the menu. While locked, holding Control + Option + Command for two seconds also disables the lock.

## First run

1. Start a YouTube video. Move the pointer to the top of the screen to reveal the menu bar in full screen. Click TinyPause in the Dock and choose Test for 15 seconds.
2. If macOS asks, enable TinyPause under System Settings > Privacy & Security > Accessibility. On Monterey use System Preferences > Security & Privacy > Privacy. Reopen the app and select the test again. The app uses a system-wide event filter only during a session. It does not record keystrokes or use the network.
3. Look for the lock message. Check Space, K, mouse clicks, trackpad scrolling and Touch Bar taps. Let the timer expire and confirm normal typing and clicks return. Repeat and try the toggle shortcut to disable early. Test again in full screen and hold Control + Option + Command together for two seconds to unlock early. Release all three keys before typing. If this shortcut fails, wait for the timer. Sleep or a session switch also requests an unlock.
4. After testing both unlock methods, use **Lock until I unlock**. Optional timers of 5, 15, 30 or 60 minutes remain in the TP menu. If both shortcuts fail during an untimed session, close the MacBook lid to put it to sleep, then reopen it. Disconnect external displays first if using closed-display mode. You must turn it on for each viewing session. It covers input across apps and displays.

## Touch Bar and limits

For the inactive label, choose System Settings > Keyboard > Touch Bar Settings > Touch Bar shows > App Controls and turn off Show Control Strip. Remember your original choices to restore later. These are manual system settings. The transparent window must stay in focus. Losing focus ends the lock. If the video leaves full screen, try YouTube theatre mode.

This is a convenience tool for supervised viewing. It cannot guarantee blocking system gestures, media controls, secure shortcuts, Touch ID or the power button. macOS may disable the filter, ending protection early. It does not skip ads, dismiss playback prompts or start automatically. Check the closed padlock if unsure.

To remove, unlock, quit from the padlock menu, remove the Accessibility permission and move ~/Applications/TinyPause.app to the Bin.

For maintainers who want to experiment with a macOS installer, see [optional packaging](PACKAGING.md).

## Contributing

Run `cc -std=c11 -Wall -Werror test.c -o /tmp/tinypause-test && /tmp/tinypause-test` to check the lock logic. For input changes, try the short test in a window and in full screen. Check both unlock methods and sleep recovery. Include your macOS version and keyboard model in issue reports. Leave out personal input and private screenshots.

## Licence

[MIT](LICENSE)

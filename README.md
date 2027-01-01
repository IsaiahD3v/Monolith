


<h1 align="center"> Monolith </h1>
<p align="center">
  <img width="256" height="256" alt="Monolith Icon-iOS-Dark-1024@1x" src="https://github.com/user-attachments/assets/57eab85b-23ef-47d8-a290-9122b74f1b43" />
</p>


Monolith is a lightweight debloated code editor built with clean ui and agents in mind
built on with [blood lang ](https://github.com/anomalyco/blood) the objective is to have
it running while consuming the least system resources possible while providing minimaly
decent UI. its also meant to stay out of your way.

<p align="center">
  <img width="2288" height="1112" alt="BloodBuilt" src="https://github.com/user-attachments/assets/0668d53d-dba0-4da5-8560-3fd35d2004d8" />
</p>

</div>


Monolith is a lightweight code editor built with clean ui and agents in mind
built with [blood lang ](https://github.com/anomalyco/blood) the objective is to have
it running while consuming the least system resources possible while providing minimaly
decent UI.

<img width="1280" height="800" alt="image" src="https://github.com/user-attachments/assets/270b2917-1b23-49fe-8046-c6abb579a0c4" />
<img width="1280" height="800" alt="image" src="https://github.com/user-attachments/assets/8c2865a4-3cc1-4016-9747-d9bd4c3e2695" />
<img width="1280" height="800" alt="image" src="https://github.com/user-attachments/assets/20ee3859-27a2-4b3b-b363-5d8afdeeba86" />
<img width="379" height="293" alt="image" src="https://github.com/user-attachments/assets/dae250d5-e489-4829-8deb-50b406ceb790" />

differently than vscode zed and the nice jet brains IDES, Monolith is meant to be clean 
with only the features one would need to do the job, (simple ones) so it doesn't require 
set up time that might be a distraction.

Monolith was made for the idea of: 
open a file -> write code -> run it -> repeat. 
for people who don't need a cockpit or cockpilot to do it.

## The idea

- Simple. The code is the page. Everything else can be hidden.
- Unbloated. A small Mac app, with no web browser inside.
  (may implement it using the WebKit inside MacOS)
- Calm. No tab clutter, no status bar, no notifications.
- Only what helps. If a tool would get between you and the code, it stays out.
  thats under my own vision tho
- Inspired on Apple Pages look-

## What it does

- Runs your file with one click. Monolith knows the language from the file's
  name. The terminal appears when you run, and goes away when you click back
  into the code. Pin it if you want it to stay.
  
- Helps you get started. If a language isn't installed, Monolith offers to
  download it. It uses home-brew and it will stay as such.
  It leaves your PATH alone. (if you want it to install to path do it urself)
- Terminals, one or many. They open in the folder you're working in.
- A file tree on the left. Create, rename, move and delete files.
- Your work is safe. If another program changes a file while you're editing
  it, Monolith asks you which version to keep. (I didn't implement any git)
- A coding agent, if you want one. Claude Code sits on the right; others are
  in the Window menu. None of them starts by itself, and you can close the
  pane for good. (ill implement a way to use pre-made skills so you can use it
  in a way it doesnt hinder joy or study, if you wanna use it for something else thats up to you)

## Make it comfortable

Click the brush in the toolbar:

- Light mode in soft cream and grey, never bright white
- A dyslexic-friendly font
- Reduced motion
- Reduced transparency

Want more control? Turn on Advanced for your own fonts, text size, line
spacing and colours. Leave it off and you'll never see any of it.

## Requirements

- Apple silicon M1 or above
- Xcode command line tools (no need for Xcode just the Apples command line tools)
- Blood 0.0.28.
  
    git clone https://github.com/IsaiahD3v/mono.git
    cd mono
    scripts/build-app.sh
    open build/Monolith.app

## A few shortcuts

| Shortcut | Action |
| :--- | :--- |
| <kbd>Cmd</kbd> + <kbd>O</kbd> | Open a folder or file |
| <kbd>Cmd</kbd> + <kbd>N</kbd> | New file |
| <kbd>Cmd</kbd> + <kbd>P</kbd> | Open a file by name |
| <kbd>Cmd</kbd> + <kbd>R</kbd> | Run |
| <kbd>Cmd</kbd> + <kbd>.</kbd> | Stop |
| <kbd>Ctrl</kbd> + <kbd>`</kbd> | Show or hide the terminal |
| <kbd>Cmd</kbd> + <kbd>Shift</kbd> + <kbd>F</kbd> | Search in the folder |
| <kbd>Cmd</kbd> + <kbd>Option</kbd> + <kbd>1</kbd> | File tree |
| <kbd>Cmd</kbd> + <kbd>Option</kbd> + <kbd>2</kbd> | Coding agent |
| <kbd>Cmd</kbd> + <kbd>Option</kbd> + <kbd>3</kbd> | Looks |


 I like command and option I dont like control.
 (different people have other needs so ill work on
  a bind-config method of my desired arctecure)

## Under the hood

The app is written in Swift with native macOS parts. Files, terminals, search
and running code are handled by backend in [Blood](https://blood-lang.org)

## architecture

It uses Modular Split-Process Architecture :p

## Third-party work

- [SwiftTerm 1.21.0](https://github.com/migueldeicaza/SwiftTerm), MIT(draws the terminals)
- [Blood 0.0.28](https://github.com/anomalyco/blood)
- [OpenDyslexic Copyright(c) 2019-07-29 Abbie Gonzalez](https://github.com/antijingoist/opendyslexic)
   names and the path when the dyslexic font is on. Licence: `Fonts/OpenDyslexic-LICENSE.txt`.
- [OpenDyslexicMono](https://github.com/ryanoasis/nerd-fonts) code and terminals when the dyslexic font is on. Licence path: `Fonts/OpenDyslexicMono-LICENSE.txt`.


## Status

NONE- it was meant for personal use only.  It is perfect if you have classes in which you experiment 
with single or few code files at once and to test algorithms on limited hardware. Never
found a code editor that matched the looks and vibes of what I desired.

It’s also very early on; It works, but it hasn't been designed for daily
use yet, so keep your projects in GitHub or somewhere else.

I also wanted to do something open source, therefore it came to life.
(is this open source? I hope It is)

you can do whatever with this repo, if you want to contribute to it and help me say I have done 
something minimal for opensource you can submit a pr or find me at this [email](isaias.silva2@estudante.ifms.edu.br)

and no idk what I am doing

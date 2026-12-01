-- Mouse-only triage for a UI hang: save evidence first, then offer Force Quit / Restart skhd.
-- Built into ~/Applications/Hang Check.app by setup.sh; click it from the Dock.
display notification "Collecting samples and logs…" with title "Hang Check"
set script_path to POSIX path of (path to resource "hang-check.sh")
set result_lines to paragraphs of (do shell script quoted form of script_path)
set report_dir to item 1 of result_lines

set hung_pids to {}
set hung_names to {}
repeat with a_line in rest of result_lines
	set AppleScript's text item delimiters to tab
	set parts to text items of a_line
	set AppleScript's text item delimiters to ""
	if (count of parts) ≥ 2 then
		set end of hung_pids to item 1 of parts
		set end of hung_names to item 2 of parts
	end if
end repeat

activate
if hung_pids is {} then
	set msg to "No app is marked Not Responding." & return & return & "Saved: " & report_dir
	set choice to button returned of (display dialog msg with title "Hang Check" buttons {"Open Report", "Restart skhd", "Done"} default button "Done" giving up after 600)
else
	set AppleScript's text item delimiters to ", "
	set names_text to hung_names as text
	set AppleScript's text item delimiters to ""
	set msg to "Not Responding: " & names_text & return & return & "Saved: " & report_dir
	set choice to button returned of (display dialog msg with title "Hang Check" buttons {"Force Quit", "Restart skhd", "Done"} default button "Done" giving up after 600)
end if

if choice is "Force Quit" then
	set AppleScript's text item delimiters to " "
	set pid_text to hung_pids as text
	set AppleScript's text item delimiters to ""
	do shell script "kill -9 " & pid_text & " >> " & quoted form of (report_dir & "/actions.txt") & " 2>&1; echo 'force quit: " & pid_text & "' >> " & quoted form of (report_dir & "/actions.txt")
	display notification "Force quit: " & names_text with title "Hang Check"
else if choice is "Restart skhd" then
	do shell script "echo 'restart skhd' >> " & quoted form of (report_dir & "/actions.txt") & "; pkill -9 -x skhd; sleep 0.5; launchctl kickstart gui/$(id -u)/com.koekeishiya.skhd"
	display notification "skhd restarted" with title "Hang Check"
else if choice is "Open Report" then
	do shell script "open " & quoted form of report_dir
end if

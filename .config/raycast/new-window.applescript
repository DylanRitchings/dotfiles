-- Click the app's "New … Window" item in its File menu (menu bar item 3) without
-- activating it, so AeroSpace puts the new window on the focused workspace.
-- Prints the clicked item's name, or nothing if the app has no such item.
on run argv
	set bundleId to item 1 of argv
	tell application "System Events"
		tell (first process whose bundle identifier is bundleId)
			repeat with i in menu items of menu 1 of menu bar item 3 of menu bar 1
				set n to name of i
				if n is not missing value and n starts with "New" and n contains "Window" ¬
					and n does not contain "Private" and n does not contain "Incognito" then
					click i
					return n
				end if
			end repeat
		end tell
	end tell
	return ""
end run

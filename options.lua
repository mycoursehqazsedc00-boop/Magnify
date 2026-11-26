local function Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage('|cffffdc7aMagnify|cffffffff: ' .. msg)
end

local function FormatBool(val)
	return val and '|cff4dd23denabled|cffffffff' or '|cffce2323disabled|cffffffff'
end

SLASH_MAGNIFY1 = '/magnify'
SlashCmdList['MAGNIFY'] = function(msg)
	if Magnify_EnsureSettings then
		Magnify_EnsureSettings()
	end

	local args = {}
	local i = 1
	for token in string.gfind(string.lower(msg or ''), '%S+') do
		args[i] = token
		i = i + 1
	end

	if not args[1] or args[1] == 'help' then
		DEFAULT_CHAT_FRAME:AddMessage('|cffffdc7aMagnify |cffffffffoptions')
		DEFAULT_CHAT_FRAME:AddMessage(' ')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffstatus - show current settings')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffarrow flash - toggle player indicator arrow flash')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffarrow scale <0.2-5.0> - set player arrow scale')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffzoom reset - toggle resetting zoom upon closing the map')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffzoom max <1.2-5.0> - set max world map zoom')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffzoom step <0.05-1.0> - set mousewheel zoom step')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffsmooth - toggle smooth zoom animation')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffauto center - toggle auto-centering on player when opening zoomed map')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffpin scale - toggle inverse scaling for party/raid/corpse/MMM pins')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffping - toggle 2D world map ping ring')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffcoords - toggle Magnify map coordinates')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffcenter - center zoomed map on player')
		DEFAULT_CHAT_FRAME:AddMessage('|cffcecece/magnify |cffffffffreset - restore default settings')
	elseif args[1] == 'status' then
		DEFAULT_CHAT_FRAME:AddMessage('|cffffdc7aMagnify |cffffffffstatus:')
		DEFAULT_CHAT_FRAME:AddMessage('  Arrow flash: ' .. FormatBool(Magnify_Settings['arrow_flash']))
		DEFAULT_CHAT_FRAME:AddMessage('  Arrow scale: |cff3083dd' .. string.format('%.2f', Magnify_Settings['arrow_scale']) .. '|cffffffff')
		DEFAULT_CHAT_FRAME:AddMessage('  Max zoom: |cff3083dd' .. string.format('%.2fx', Magnify_Settings['max_zoom']) .. '|cffffffff')
		DEFAULT_CHAT_FRAME:AddMessage('  Zoom step: |cff3083dd' .. string.format('%.2f', Magnify_Settings['zoom_step']) .. '|cffffffff')
		DEFAULT_CHAT_FRAME:AddMessage('  Smooth zoom: ' .. FormatBool(Magnify_Settings['smooth_zoom']))
		DEFAULT_CHAT_FRAME:AddMessage('  Zoom reset on close: ' .. FormatBool(Magnify_Settings['zoom_reset']))
		DEFAULT_CHAT_FRAME:AddMessage('  Auto-center on open: ' .. FormatBool(Magnify_Settings['auto_center']))
		DEFAULT_CHAT_FRAME:AddMessage('  Pin inverse scale: ' .. FormatBool(Magnify_Settings['pin_scale']))
		DEFAULT_CHAT_FRAME:AddMessage('  2D ping ring: ' .. FormatBool(Magnify_Settings['ping_ring']))
		DEFAULT_CHAT_FRAME:AddMessage('  Coordinates: ' .. FormatBool(Magnify_Settings['show_coords']))
	elseif args[1] == 'arrow' then
		if args[2] == 'flash' then
			Magnify_Settings['arrow_flash'] = not Magnify_Settings['arrow_flash']
			Print('World map player arrow flash ' .. FormatBool(Magnify_Settings['arrow_flash']) .. '.')
		elseif args[2] == 'scale' then
			local val = tonumber(args[3])
			if val and val >= 0.2 and val <= 5.0 then
				Magnify_Settings['arrow_scale'] = val
				if Magnify_ApplySettings then Magnify_ApplySettings() end
				Print('World map player arrow scale set to |cff3083dd' .. string.format('%.2f', val) .. '|cffffffff.')
			else
				Print('Invalid scale. Use a number between |cff3083dd0.2|cffffffff and |cff3083dd5.0|cffffffff.')
			end
		else
			Print('Usage: /magnify arrow flash | /magnify arrow scale <0.2-5.0>')
		end
	elseif args[1] == 'zoom' then
		if args[2] == 'reset' then
			Magnify_Settings['zoom_reset'] = not Magnify_Settings['zoom_reset']
			Print('World map zoom level will be |cff3083dd' .. (Magnify_Settings['zoom_reset'] and 'reset' or 'saved') .. '|cffffffff after closing the map.')
		elseif args[2] == 'max' then
			local val = tonumber(args[3])
			if val and val >= 1.2 and val <= 5.0 then
				Magnify_Settings['max_zoom'] = val
				if Magnify_ApplySettings then Magnify_ApplySettings() end
				Print('Max world map zoom level set to |cff3083dd' .. string.format('%.2fx', val) .. '|cffffffff.')
			else
				Print('Invalid max zoom. Use a number between |cff3083dd1.2|cffffffff and |cff3083dd5.0|cffffffff.')
			end
		elseif args[2] == 'step' then
			local val = tonumber(args[3])
			if val and val >= 0.05 and val <= 1.0 then
				Magnify_Settings['zoom_step'] = val
				if Magnify_ApplySettings then Magnify_ApplySettings() end
				Print('Mousewheel zoom step set to |cff3083dd' .. string.format('%.2f', val) .. '|cffffffff.')
			else
				Print('Invalid zoom step. Use a number between |cff3083dd0.05|cffffffff and |cff3083dd1.0|cffffffff.')
			end
		else
			Print('Usage: /magnify zoom reset | /magnify zoom max <1.2-5.0> | /magnify zoom step <0.05-1.0>')
		end
	elseif args[1] == 'smooth' then
		Magnify_Settings['smooth_zoom'] = not Magnify_Settings['smooth_zoom']
		Print('Smooth zoom animation ' .. FormatBool(Magnify_Settings['smooth_zoom']) .. '.')
	elseif args[1] == 'auto' and args[2] == 'center' then
		Magnify_Settings['auto_center'] = not Magnify_Settings['auto_center']
		Print('Auto-center on player when opening zoomed map ' .. FormatBool(Magnify_Settings['auto_center']) .. '.')
	elseif args[1] == 'pin' and args[2] == 'scale' then
		Magnify_Settings['pin_scale'] = not Magnify_Settings['pin_scale']
		if Magnify_ApplySettings then Magnify_ApplySettings() end
		Print('Party/raid/corpse/MMM pin inverse scaling ' .. FormatBool(Magnify_Settings['pin_scale']) .. '.')
	elseif args[1] == 'ping' then
		Magnify_Settings['ping_ring'] = not Magnify_Settings['ping_ring']
		Print('2D world map ping ring ' .. FormatBool(Magnify_Settings['ping_ring']) .. '.')
	elseif args[1] == 'coords' then
		Magnify_Settings['show_coords'] = not Magnify_Settings['show_coords']
		if Magnify_ApplySettings then Magnify_ApplySettings() end
		Print('Map coordinates ' .. FormatBool(Magnify_Settings['show_coords']) .. '.')
	elseif args[1] == 'center' then
		if Magnify_CenterOnPlayer and Magnify_CenterOnPlayer(false) then
			Print('Centered zoomed map on player.')
		else
			Print('Map must be zoomed in on your current zone to center on player.')
		end
	elseif args[1] == 'reset' then
		if Magnify_ResetSettings then
			Magnify_ResetSettings()
		end
		Print('Settings restored to defaults.')
	else
		Print('Unknown command. Type |cffcecece/magnify|cffffffff for help.')
	end
end

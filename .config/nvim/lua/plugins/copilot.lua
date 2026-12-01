return {
	'zbirenbaum/copilot.lua',
	cmd = 'Copilot',
	event = 'InsertEnter',
	opts = {
		-- Suggestions are shown through blink.cmp (blink-copilot), not copilot.lua's own UI
		suggestion = { enabled = false },
		panel = { enabled = false },
		filetypes = {
			markdown = true,
			help = false,
		},
	},
}

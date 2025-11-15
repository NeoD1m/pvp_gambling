--[[
	Slot Machine logic for generating results and calculating payouts
	Future-proof: Symbol and payout data in configurable table for upgrades
]]

local Random = Random.new()

-- Symbol definitions with payout values
-- This can be extended for upgrades in the future
export type Symbol = {
	name: string,
	payout: number,
	icon: string?, -- For future UI implementation
}

local SYMBOLS: {Symbol} = {
	{ name = "Cherry", payout = 10 },
	{ name = "Lemon", payout = 20 },
	{ name = "Orange", payout = 30 },
	{ name = "Bell", payout = 50 },
	{ name = "Bar", payout = 100 },
	{ name = "Seven", payout = 200 },
}

export type SlotResult = {
	symbols: {Symbol},
	totalPayout: number,
}

local SlotMachine = {}

-- Generate a random slot result (3 reels)
function SlotMachine.spin(): SlotResult
	local symbols: {Symbol} = {}
	local totalPayout = 0
	
	for i = 1, 3 do
		local randomIndex = Random:NextInteger(1, #SYMBOLS)
		local symbol = SYMBOLS[randomIndex]
		table.insert(symbols, symbol)
		totalPayout += symbol.payout
	end
	
	return {
		symbols = symbols,
		totalPayout = totalPayout,
	}
end

-- Get all available symbols (for future upgrades)
function SlotMachine.getSymbols(): {Symbol}
	return SYMBOLS
end

-- Set symbols (for future upgrades)
function SlotMachine.setSymbols(newSymbols: {Symbol})
	SYMBOLS = newSymbols
end

return SlotMachine


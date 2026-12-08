local Utils = {}

--> types

export type FilterType = "Exclude" | "Include" | "KeysOnly" | "IndexesOnly" | "Duplicated" | "NonDuplicated"
export type SearchParams = "KeysOnly" | "IndexesOnly" | nil

-->

--> Functions

function GetLength(tbl)
	local counter = 0
	for i, _ in tbl do
		counter += 1
	end

	return counter
end


function isKey(index, length): boolean
	if typeof(index) ~= "number" or index > length  or index < 1 then
		return true
	end

	return false
end


function CopyToTable(tableA:{}, tableB:{}): {}?
	local length = GetLength(tableA)

	for index, val in tableA do
		if isKey(index, length) then
			tableB[index] = val
		else
			table.insert(tableB, val)
		end
	end

	return tableB
end

--functions used by Utils.Filter
local filterFunctions = {

	["Exclude"] = function(tbl, value): {}
		local newT = CopyToTable(tbl, {})
		local index = Utils.Find(newT, value)

		if index then
			Utils.Remove(newT, index)
		end

		return newT
	end,


	["Include"] = function(tbl, value): {}
		local newT = CopyToTable(tbl, {})
		table.insert(newT, value)
		return newT
	end,

	--returns a table containing only keys (dictionary)
	["KeysOnly"] = function(tbl): {}
		local newT = CopyToTable(tbl, {})

		for i, v in newT do
			if isKey(i, GetLength(newT)) then continue end
			Utils.Remove(newT, i)
		end

		return newT
	end,

	--returns a table containing only indexes
	["IndexesOnly"] = function(tbl): {}
		local newT = CopyToTable(tbl, {})

		for k, v in newT do
			if not isKey(k, GetLength(newT)) then continue end
			newT[k] = nil
		end

		return newT
	end,

	--returns a table containing duplicates values only
	["Duplicated"] = function(tbl, value, SearchParam: SearchParams): {}
		return Utils.GetDuplicatedValue(tbl, value, SearchParam)
	end,

	--returns a table containing only non duplicated values
	["NonDuplicated"] = function(tbl, value, SearchParam: SearchParams): {}
		local newT = CopyToTable(tbl, {})

		local copies = Utils.GetDuplicatedValue(newT, value, SearchParam)
		if not copies or (copies and GetLength(copies) < 1) then return tbl end

		for i, v in copies do
			local pos = Utils.Find(newT, v)
			if pos then
				Utils.Remove(newT, pos)
			end
		end	

		return newT
	end,

}

-->

--=============================//Stuff for both Arrays and Dictionaries\\======================================================================================

--Filters the table based on the provided filter type. Returns a new filtered table or an empty table
function Utils.Filter(tbl: {}, filterType: FilterType, value: any, SearchParam: SearchParams): {}
	local func = filterFunctions[filterType]
	if not func then 
		warn(`no functions found for filter type "{filterType}"`) 
		return {} 
	end

	return func(tbl, value, SearchParam)
end


--Sets the value of the provided index/key inside the table to nil
function Utils.Remove(tbl: {}, index: number | string)
	if isKey(index, GetLength(tbl)) then
		for k, v in tbl do
			if k == index then tbl[k] = nil end
		end

	else
		table.remove(tbl, tonumber(index))
	end
end


--[[inserts the provded value into the last index of the table, unless it is a key value pair and an already existing key is specified. 
If a key is provided but not found inside the table, it sets the value of the key to the provided value]]
function Utils.Insert(tbl: {}, value: any, key: string?, insertToLastIndex: boolean): number?
	local lastPos = GetLength(tbl)

	if key and isKey(key, GetLength(tbl))then
		if insertToLastIndex and typeof(key) == "number" then
			tbl[lastPos] = value
			return lastPos
		end
		tbl[key] = value
	else
		tbl[lastPos] = value
		return lastPos
	end
	return nil
end


--returns the first index/key of the value inside of the table if found, otherwise returns false. In other words, table.Find but it works for both arrays and dictionaries
function Utils.Find(tbl: {}, value: any, SearchParam: SearchParams): number | string |false
	local length = GetLength(tbl)

	for i, v in tbl do	
		if SearchParam == "KeysOnly" and not isKey(i, length) then continue end
		if SearchParam == "IndexesOnly" and isKey(i, length) then continue end

		if v == value then
			return i
		end
	end
	return false
end


--Returns true if the table is a dictionary, and false if it is an array
function Utils.IsDictionary(tbl: {}): boolean
	local foundKey = false
	local length = GetLength(	tbl)

	for index, _ in tbl do
		if isKey(index, length) then
			foundKey = true
			break
		end
	end	

	return foundKey
end


--[[table.find but you can see if the value is found in both tableA and tableB. Works with arrays and dictionaries]]
function Utils.FindInTables(tableA: {}, tableB: {}, value: any, SearchParam: SearchParams): (number | string | false, number | string | false)
	if not tableA or not tableB then 
		warn("missing tables") 
		return false, false
	end

	local itemInTabA = Utils.Find(tableA, value, SearchParam)
	local itemInTabB = Utils.Find(tableB, value, SearchParam)

	if itemInTabA  and itemInTabB then
		return itemInTabA, itemInTabB
	end

	return false, false
end


--returns the length (the amount of items inside) of the table. In other words, #Array but for works for both arrays and dictionaries.
function Utils.GetLength(tbl: {[string]:any}): number
	if not tbl then return 0 end

	local count = 0

	for key, _ in tbl do
		count +=1
	end

	return count
end


--returns the highest number inside the table. Works with dictionaries, arrays and arrays with keys
function Utils.GetHighest(tbl: {}): number
	local newT = {}
	for i, v in tbl do
		table.insert(newT, v)
	end

	return math.max(table.unpack(newT or {0}))
end

--returns the lowest number inside the table. Works with dictionaries, arrays and arrays with keys
function Utils.GetLowest(tbl: {}):number
	local newT = {}
	for i, v in tbl do
		table.insert(newT, v)
	end

	return math.min(table.unpack(newT or {0})) 
end

--[[Returns a table containing copies of the provided value inside of a table. 
If the provided value is nil it returns a table containing every duplicated value in the table]]
function Utils.GetDuplicatedValue(tbl: {}, value: any, SearchParam: SearchParams)
	local dupes = {}
	local originalItems = {}
	local length = GetLength(tbl)

	local foundItems = {}

	if value ~= nil then
		for index, item in tbl do
			if SearchParam == "KeysOnly" and not isKey(index, length) then continue end
			if SearchParam == "IndexesOnly" and isKey(index, length) then continue end

			if item == value then
				if not table.find(originalItems, item) then
					table.insert(originalItems, item)
				else
					table.insert(dupes, value)
				end
			end
		end
	else
		for index, item in tbl do
			if SearchParam == "KeysOnly" and not isKey(index, length) then continue end
			if SearchParam == "IndexesOnly" and isKey(index, length) then continue end

			if foundItems[item] then
				table.insert(dupes, item)
			else
				foundItems[item] = true
			end
		end
	end
	return dupes
end


--Combines the provided tables into one new table.
function Utils.Merge(tableA, tableB, ignore: {number | string}): {}
	local newTable = {}
	local lengthA = GetLength(tableA)
	local lengthB = GetLength(tableB)
	if not ignore then ignore = {} end

	for i, v in tableA do
		if table.find(ignore, i) then continue end

		if isKey(i, lengthA) then
			newTable[i] = v
		else
			table.insert(newTable, v)
		end
	end

	for i, v in tableB do
		if table.find(ignore, i) then continue end

		if isKey(i, lengthB) then
			newTable[i] = v
		else
			table.insert(newTable, v)
		end
	end

	return newTable
end


--Creates a copy of the provided table and randomizes the position of every value inside that table.
function Utils.Randomize(tbl: {}, seed: number): {}
	local rng  = Random.new()
	local newTable = {}
	local keys, values = {}, {}

	if seed then
		rng = Random.new(seed)
	end

	for index, val in tbl do
		newTable[index] = val

		if Utils.IsDictionary(tbl) then
			table.insert(keys, index)
			table.insert(values, val)
		end
	end

	rng:Shuffle(newTable)
	rng:Shuffle(values)

	for index, key in keys do
		newTable[key] = values[index]
	end

	return newTable
end


--[[Converts a table into an array or dictionary depending on the given table type.
If converting an array to a dictionary, the key will be set to pattern + current index.
If no pattern is provided, the key will be set to "key" + current index.]]
function Utils.ConvertTo(tbl: {}, TableType: "Array" | "Dictionary", pattern: string): {}
	local length = GetLength(tbl)
	local newT = CopyToTable(tbl, {})
	if not pattern then pattern = "key" end

	if TableType == "Array" then
		for i, v in tbl do
			if not isKey(i, length) then continue end
			table.insert(newT, v)
			newT[i] = nil
		end
	elseif TableType == "Dictionary" then
		for i, v in tbl do
			if isKey(i, length) then continue end
			newT[pattern .. i] = v
			table.remove(newT, i)
		end
	end

	return newT
end


--> BTW i didnt know how to make this so i looked around the devforum and got the function from ttttbs1243 and roblox docs.
--> Link to the devforum post: https://devforum.roblox.com/t/how-to-clone-a-table-fully/2477873
--> Link to the roblox docs: https://create.roblox.com/docs/luau/tables#deep-clones 

--[[creates a deep clone of the table.]]
function Utils.DeepCopy(tbl: {}): {}
	local copy = {}

	for k,v in tbl do
		if typeof(v) == "table" then
			v = Utils.DeepCopy(v)
		else
			copy[k] = v
		end
	end

	return copy
end

--========================================//Array stuff\\======================================================================================

--Even though this is supossed to be used with arrays only, it also works with dictionaries.
function Utils.ReplaceIndexes(array: {any}, indexes: {[string]: any}, insertNonExistingIndexes: boolean): {}
	if not array or not indexes then return {} end

	local newT = CopyToTable(array, {})

	for newIndex, item in indexes do
		local KeyToNumber = tonumber(newIndex)

		if insertNonExistingIndexes and not newT[KeyToNumber] then
			table.insert(newT, item)

		elseif not newT[KeyToNumber] and not insertNonExistingIndexes then
			continue
		end

		newT[KeyToNumber] = item
	end

	return newT
end


--[[Sets every value of the array to be the provided value, if no value is passed, it sets it to 0.
startPoint is the index to start from (4 will start counting from index 4 and ignore everything before it) 
and endPoint is where to end (endPoint 6 will ignore everything past index 6). This is literally C# array.Clear but you can choose a default
value]]
function Utils.ResetArray(array: {}, value: any, startPoint: number, endPoint: number): number
	local changedValues = 0
	if not array then return changedValues end
	if value == nil then value = 0 end

	if Utils.IsDictionary(array) then
		return changedValues
	end

	if not endPoint then
		endPoint = GetLength(array)
	end

	if startPoint then 
		for index, item in array do
			if (index < startPoint) or (index > endPoint) then continue end
			item = value
			changedValues += 1
		end
	else
		for index, item in array do
			if (index > endPoint) then continue end
			item = value
			changedValues += 1
		end	
	end
	return changedValues
end
--======================================//Dictionary stuff\\======================================================================================

--Looks for an key that's the same as the provided key and returns it.
function Utils.FindKey(dictionary: {[string]: any}, key: string): boolean
	if not dictionary or not key then return false end
	if not Utils.IsDictionary(dictionary) then 
		return false 
	end

	for _key, _ in dictionary do
		if _key == key then 
			return true
		end
	end

	return false
end

return Utils

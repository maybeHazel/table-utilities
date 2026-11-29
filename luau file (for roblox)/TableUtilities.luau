local VisualizationModeService = game:GetService("VisualizationModeService")
local Utils = {}

const errorMessages = {
	[0] = "expected array but got dictionary";
	[1] = "missing properties";
	[2] = "expected dictionary but got array instead";

}

--> types

export type Array = {[number]: any}
export type Dictionary = {[string]: any} 
--[[i thought this would show up like {[string]: value} when you hover over something that has this type but, apparently
	it only shows "Dictionary" so, i guess there wont be any use for this. I'll leave this here just in case though.
	You can do MyDict: Utils.Dictionary or, since this isnt used anywhere in the codde you can just delete this if you want to.
	Same thing goes for the Array type.
]]

export type FilterType = "Exclude" | "Include" | "KeysOnly" | "IndexesOnly" | "Duplicated" | "NonDuplicated"
export type SearchParams = "KeysOnly" | "IndexesOnly"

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
		local newT = CopyToTable(tbl, {})

		if value ~= nil then
			local copies = Utils.GetDuplicatedValue(newT, value, SearchParam)
			if not copies or (copies and GetLength(copies) < 1) then return newT end

			newT = copies
		else
			local _, copies = Utils.GetDuplicatedValues(newT, SearchParam)
			newT = copies
		end	

		return newT
	end,

	--returns a table containing only non duplicated values
	["NonDuplicated"] = function(tbl, value, SearchParam: SearchParams): {}
		local newT = CopyToTable(tbl, {})

		if value then
			local copies = Utils.GetDuplicatedValue(newT, value, SearchParam)
			if not copies or (copies and GetLength(copies) < 1) then return tbl end

			for i, v in copies do
				local pos = Utils.Find(newT, v)
				if pos then
					Utils.Remove(newT, pos)
				end
			end	
		else
			local copies = Utils.GetDuplicatedValues(tbl, SearchParam)
			if not copies or (copies and GetLength(copies) < 1) then return tbl end

			for i, v in copies do
				local pos = Utils.Find(newT, v)
				if pos then
					Utils.Remove(newT, pos)
				end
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
		table.remove(tbl, index)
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
	local length = GetLength(tbl)

	for index, _ in tbl do
		if isKey(index, length) then
			foundKey = true
			break
		end
	end	

	return foundKey
end


--[[This is literally the same thing as doing "if table.find(arr1, value) and table.find(arr2, value)" but it works
for both arrays and dictionaries, and it is more simplified i think.
Returns both the index A and B if the item is found in both tables;
Returns false if the item is not found in both arrays;]]
function Utils.FindValueInTables(tableA: {}, tableB: {}, value: any): (number | false, number | false)
	if not tableA or not tableB then 
		warn("missing tables") 
		return false, false
	end

	if typeof(tableA) ~= "table" or typeof(tableB) ~= "table" then
		warn(`expected table for TableA and TableB but got {typeof(tableA)} for TableA and {typeof(tableB)} for TableB`)  
		return false, false
	end

	if GetLength(tableA) < 1 or GetLength(tableB) < 1 then
		warn(`Cannot search value in arrays if they dont have atleast 1 item: A/B {GetLength(tableA)}, {GetLength(tableB)}`)
		return false, false
	end

	local itemInTabA = Utils.Find(tableA, value)
	local itemInTabB = Utils.Find(tableB, value)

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


--[[Searches for indexes with duplicated values inside the provided array and puts them in two tables which are respectively returned,
the first table being a dictionary having the *duplicated values* as *Keys* and the amount of times that the duplicated value 
was found as a value, and, an array containing every single duplicated value]]
function Utils.GetDuplicatedValues(tbl: {}, SearchParam: SearchParams): ({[string]: number}, {})
	local FilteredTable = {}
	local numberOfOccurencies = {}
	local sameItems = {}
	local length = GetLength(tbl)

	for index, item in tbl do
		if SearchParam == "KeysOnly" and not isKey(index, length) then continue end
		if SearchParam == "IndexesOnly" and isKey(index, length) then continue end

		if table.find(FilteredTable, item) then
			table.insert(sameItems, item)
			numberOfOccurencies[item] += 1
		else
			table.insert(FilteredTable, item)
			numberOfOccurencies[item] = 1
		end
	end

	return numberOfOccurencies, sameItems
end


--[[looks for indexes with the same value as the provided value inside the array and places them inside of another array which gets returned]]
function Utils.GetDuplicatedValue(tbl: {}, value: any, SearchParam: SearchParams)
	local dupes = {}
	local originalItems = {}
	local length = GetLength(tbl)

	for index, item in tbl do
		if SearchParam == "KeysOnly" and not isKey(index, length) then continue end
		if SearchParam == "IndexesOnly" and isKey(index, length) then continue end

		if item == VisualizationModeService then
			if not table.find(originalItems, item) then
				table.insert(originalItems, item)
			else
				table.insert(dupes, value)
			end
		end
	end
	return dupes
end


--Combines two tables into one new table that gets returned.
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


--Randomizes the position of every value inside a copy of the provided table. The randomized copy gets returned.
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
function Utils.ConvertTableTo(tbl: {}, TableType: "Array" | "Dictionary", pattern: string): {any} | {[string]: any}
	local newT = CopyToTable(tbl, {})
	local length = GetLength(tbl)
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

--========================================//Array stuff\\======================================================================================

--Even though this is supossed to be used with arrays only, it also works with dictionaries.
function Utils.ReplaceIndexes(array: {any}, indexes: {[string]: any}, insertNonExistingIndexes: boolean): {}
	if not array or not indexes then return warn(errorMessages[1]) end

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
		warn(errorMessages[0])
		return changedValues
	end

	if (startPoint > #array) or (startPoint < #array) then
		warn(`not enough indexes to start from because startPoint is smaller or greater than the elements inside of the array: Sp = {startPoint} \n lenght of the array = {#array}`)
		return changedValues
	end

	if (endPoint > #array) or (endPoint < #array)  or (endPoint < startPoint) then
		warn(`endPoint is greater or smaller than the elements inside of the array, or, endPoint is smaller than the startPoint: ep = {endPoint} \n sp = {startPoint} \n lenght of the array = {#array}`)

		return changedValues
	end

	for index, item in array do
		if (index < startPoint) or (index > endPoint) then continue end
		item = value
		changedValues += 1
	end

	return changedValues
end

--======================================//Dictionary stuff\\======================================================================================

	--[[Looks for keys with duplicated values inside the provided dictionary and place them inside of two dictionaries, one having
	the amount of occurencies of the duplicated value and the second one is too complicated to explain so heres the structure:

	    sameOccurencies = {
	        ["value1"] = {
	            ["key1"] = number,
	            ["key2"] = number,
	            ...continue
	        },

	        ["value2"] = {
	            ["key1"] = number
	            ...continue
	        }
	    }
	]]
function Utils.GetDuplicatedValuesInDictionary(dictionary: {[string]: any}, keysOnly: boolean): ({[any]: number}, {[any]: {[string]: number}})
	if typeof(dictionary) ~= "table" then
		warn(`expected table but got {typeof(dictionary)}`)
		return
	end

	local totalOccurencies = {}
	local sameOccurencies = {}
	local keysByValue = {}
	local duplicatedTotals = {}

	for key, value in dictionary do
		if keysOnly and not isKey(key, GetLength(dictionary)) then continue end

		totalOccurencies[value] = (totalOccurencies[value] or 0) + 1

		if not keysByValue[value] then
			keysByValue[value] = {}
		end
		keysByValue[value][key] = 1
	end

	for value, count in totalOccurencies do
		if count > 1 then
			duplicatedTotals[value] = count
			sameOccurencies[value] = keysByValue[value]
		end
	end

	return duplicatedTotals, sameOccurencies
end


--Looks for an key that's the same as the provided key and returns it.
function Utils.FindKey(dictionary: {[string]: any}, key: string): string | false
	if not dictionary or not key then return false end
	if not Utils.IsDictionary(dictionary) then 
		warn(errorMessages[2])
		return false 
	end

	for _key, _ in dictionary do
		if _key == key then 
			return key
		end
	end

	return false
end

return Utils

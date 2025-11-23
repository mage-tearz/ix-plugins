local PLUGIN = PLUGIN

PLUGIN.name = "Voicelines"
PLUGIN.description = "Chainable voice lines for real serious roleplayers"
PLUGIN.author = "mage.tearz"

ix.voice = ix.voice or {}
ix.voice.list = ix.voice.list or {}
ix.voice.classes = ix.voice.classes or {}
ix.voice.chatTypes = ix.voice.chatTypes or {}

-- Chat-types you want voicelines to work through
ix.voice.chatTypes["ic"] = true
ix.voice.chatTypes["w"] = true
ix.voice.chatTypes["y"] = true
ix.voice.chatTypes["radio"] = true

function ix.voice.RegisterClass( id, canUse, modify )
    ix.voice.classes[id] = { id = id, CanUse = canUse, Modify = modify }
    ix.voice.list[id] = ix.voice.list[id] or {}
end

function ix.voice.GetClasses( client )
    local classes = {}

    for id, class in pairs( ix.voice.classes ) do
        if class.CanUse( client ) then
            classes[#classes + 1] = class
        end
    end

    return classes
end

function ix.voice.Line( class, trigger, textReplacement, soundPath )
    trigger = trigger:lower()
    ix.voice.list[class][trigger] = { rep = textReplacement, snd = soundPath }
end

-- ik
local MAX_LINES = 9
function ix.voice.Parse( class, text )
	local info = ix.voice.list[class]
	if not info then return end

	local output = {}
	local original = string.Explode( " ", text )
	local exploded = string.Explode( " ", text:lower() )
	local phrase = ""
	local skip = 0
	local current = 0

	for k, v in ipairs(exploded) do
		if (k < skip) then
			continue
		end

		if (current < MAX_LINES) then
			local i = k
			local key = v

			local nextValue, nextKey

			while (true) do
				i = i + 1
				nextValue = exploded[i]

				if (!nextValue) then
					break
				end

				nextKey = key.." "..nextValue

				if (!info[nextKey]) then
					i = i + 1

					local nextValue2 = exploded[i]
					local nextKey2 = nextKey.." "..(nextValue2 or "")

					if (!nextValue2 or !info[nextKey2]) then
						i = i - 1

						break
					end

					nextKey = nextKey2
				end

				key = nextKey
			end

			if (info[key]) then
				local source = info[key].snd
				
				if (type(source) == "table") then
					source = table.Random(source)
				else
					source = tostring(source)
				end
				
				output[#output + 1] = {source, 0.05}
				phrase = phrase..info[key].rep.." "
				skip = i
				current = current + 1

				continue
			end
		end

		phrase = phrase..original[k].." "
	end
	
	if phrase:sub( #phrase, #phrase ) == " " then
		phrase = phrase:sub( 1, -2 )
	end

	return #output > 0 and output or nil, phrase
end


function PLUGIN:PlayerMessageSend( sender, classID, message, anon, receivers, rawText )
	if not ix.voice.chatTypes[classID] then return end
	for _, class in ipairs( ix.voice.GetClasses( sender ) ) do

		local sounds, message = ix.voice.Parse( class.id, rawText )

		if sounds then
			local volume = 80

			if class.Modify then
				if class.Modify( sender, sounds, classID, message ) == false then
					continue
				end
			end

            local senderPos = sender:GetPos()
            local filter = RecipientFilter()

            for v, k in pairs( player.GetAll() ) do
                if k:GetPos():DistToSqr( senderPos ) < 600 ^ 2 then
                    netstream.Start( k, "voicePlay", sounds, volume, sender:EntIndex() )
                end
            end

            if classID == "radio" then
                for v,k in ipairs(player.GetAll()) do
                    if k:IsPolice() and k != sender then
                        netstream.Start(k, "voicePlay", sounds, volume * 0.5)
                    end
                end
            end

            if classID == "bandRadio" then
                local myClass = sender:GetCharacter():GetClass()
                for v,k in ipairs( team.GetPlayers( FACTION_FIVEOH ) ) do
                    local kClass = k:GetCharacter():GetClass()
                    
                    if ( myClass == kClass ) and k != sender then
                        netstream.Start( k, "voicePlay", sounds, volume * 0.5 )
                    end
                end
            end

			return message
		end
	end
end

if CLIENT then
    netstream.Hook( "voicePlay", function( sounds, volume, index )
        if not sounds or #sounds == 0 then
            return
        end
        
        if index then
            local client = Entity( index )
    
            if IsValid( client ) then
                ix.util.EmitQueuedSounds( client, sounds, nil, 0.02, volume )
            end
        else
            ix.util.EmitQueuedSounds( LocalPlayer(), sounds, nil, 0.02, volume )
        end
    end )
end




local METROCOP_BEEPS = {
    on = {
        "npc/metropolice/vo/on1.wav",
        "npc/metropolice/vo/on2.wav"
    },
    off = {
        "npc/metropolice/vo/off1.wav",
        "npc/metropolice/vo/off2.wav",
        "npc/metropolice/vo/off3.wav",
        "npc/metropolice/vo/off4.wav"
    },
}

-- this is where you create voiceline categories
ix.voice.RegisterClass(
	"metrocop",
	function( client )
		-- only let metrocops use this one
		return client:Team() == FACTION_POLICE
	end,
	function(client, sounds, chatType)
		local beeps = METROCOP_BEEPS
		table.insert( sounds, 1, { ( table.Random( beeps.on ) ), 0 } )
		sounds[#sounds + 1] = { ( table.Random( beeps.off ) ), nil, 0 }
	end
)

-- voiceline class, trigger phrase, text sent into chat, sound played
ix.voice.Line("metrocop", "11-44", "Get that 11-44 inbound, we're cleaning up now.", "npc/metropolice/vo/get11-44inboundcleaningup.wav")
ix.voice.Line("metrocop", "INVESTIGATING 10-103", "Investigating 10-103", "npc/metropolice/vo/investigating10-103.wav")
ix.voice.Line("metrocop", "IS 10-108", "is 10-108", "npc/metropolice/vo/is10-108.wav")
ix.voice.Line("metrocop", "FIRE DISLOCATE", "Fire to dislocate that interpose!", "npc/metropolice/vo/firetodislocateinterpose.wav")
ix.voice.Line("metrocop", "DISP APB", "Disp. updating APB likeness.", "npc/metropolice/vo/dispupdatingapb.wav")
ix.voice.Line("metrocop", "SUSPECT INCURSION", "Disp. reports suspect incursion at location", "npc/metropolice/vo/dispreportssuspectincursion.wav")
ix.voice.Line("metrocop", "NEED 10-78", "Dispatch I need 10-78, officer in trouble!", "npc/metropolice/vo/dispatchineed10-78.wav")
ix.voice.Line("metrocop", "DESIGNATE SUSPECT", "Designate suspect as", "npc/metropolice/vo/designatesuspectas.wav")
ix.voice.Line("metrocop", "PERIMETER AT", "CP, we need to establish a perimeter at", "npc/metropolice/vo/cpweneedtoestablishaperimeterat.wav")
ix.voice.Line("metrocop", "LOCATION REPORT", "CP requests all units... uhh location, report in.", "npc/metropolice/vo/cprequestsallunitsreportin.wav")
ix.voice.Line("metrocop", "NO CONTAINMENT", "CP is overrun, we have no containment!", "npc/metropolice/vo/cpisoverrunwehavenocontainment.wav")
ix.voice.Line("metrocop", "CP COMPROMISED", "CP is compromised, re-establish!", "npc/metropolice/vo/cpiscompromised.wav")
ix.voice.Line("metrocop", "CONTROL 100", "Control is 100% this location, no sign of that 647-E.")
ix.voice.Line("metrocop", "CONTACT 243", "Contact with 243 suspect, my 10-20 is", "npc/metropolice/vo/contactwith243suspect.wav")
ix.voice.Line("metrocop", "ADW 10-0", "Confirmed ADW on that suspect, 10-0.", "npc/metropolice/vo/confirmadw.wav")
ix.voice.Line("metrocop", "CODE 7", "Code 7.", "npc/metropolice/vo/code7.wav")
ix.voice.Line("metrocop", "CODE 100", "Code 100.", "npc/metropolice/vo/code100.wav")
ix.voice.Line("metrocop", "NO 647", "Clear, no 647, no 10-107.","npc/metropolice/vo/clearno647no10-107.wav")
ix.voice.Line("metrocop", "CLEAR CODE 100", "Clear and code 100.", "npc/metropolice/vo/clearandcode100.wav")
ix.voice.Line("metrocop", "READY CLEANOUT", "Classify subject name as DB, this block ready for cleanout.", "npc/metropolice/vo/classifyasdbthisblockready.wav")
ix.voice.Line("metrocop", "CHECK MISCOUNT", "Check for miscount.", "npc/metropolice/vo/checkformiscount.wav")
ix.voice.Line("metrocop", "BUGS LOOSE", "We have bugs on the loose.", "npc/metropolice/vo/bugsontheloose.wav")
ix.voice.Line("metrocop", "BLOCK HOLDING", "Block is holding, cohesive.", "npc/metropolice/vo/blockisholdingcohesive.wav")
ix.voice.Line("metrocop", "IM OUT", "Back me up, I'm out.", "npc/metropolice/vo/backmeupimout.wav")
ix.voice.Line("metrocop", "AT CHECKPOINT", "at checkpoint.", "npc/metropolice/vo/atcheckpoint.wav")
ix.voice.Line("metrocop", "647E READING", "Anyone else pick up uhh... 647-E reading?", "npc/metropolice/vo/anyonepickup647e.wav")
ix.voice.Line("metrocop", "RESPONDING CODE 3", "All units at location, responding code three.", "npc/metropolice/vo/allunitsrespondcode3.wav")
ix.voice.Line("metrocop", "LOCATION SUSPECT", "All units, report location of suspect.", "npc/metropolice/vo/allunitsreportlocationsuspect.wav")
ix.voice.Line("metrocop", "MAINTAIN CP", "All units, maintain this CP!", "npc/metropolice/vo/allunitsmaintainthiscp.wav")
ix.voice.Line("metrocop", "CODE 2", "All units, code two.", "npc/metropolice/vo/allunitscode2.wav")
ix.voice.Line("metrocop", "ALL UNITS CLOSE", "All units, close on suspect.", "npc/metropolice/vo/allunitscloseonsuspect.wav")
ix.voice.Line("metrocop", "34S AT", "All units BOL, we have 34-S at", "npc/metropolice/vo/allunitsbol34sat.wav")
ix.voice.Line("metrocop", "YOU CAN GO", "Alright, you can go.", "npc/metropolice/vo/allrightyoucango.wav")
ix.voice.Line("metrocop", "VICE", "Vice", "npc/metropolice/vo/vice.wav")
ix.voice.Line("metrocop", "VICTOR", "Victor", "npc/metropolice/vo/victor.wav")
ix.voice.Line("metrocop", "WARNING GIVEN", "Second warning given!", "npc/metropolice/vo/secondwarning.wav")
ix.voice.Line("metrocop", "10-4", "10-4.", "npc/metropolice/vo/ten4.wav" )
ix.voice.Line("metrocop", "11-99", "11-99, officer needs assistance.", "npc/metropolice/vo/11-99officerneedsassistance.wav" )
ix.voice.Line("metrocop", "404 ZONE", "404 zone", "npc/metropolice/vo/404zone.wav")
ix.voice.Line("metrocop", "63", "63, criminal trespass.", "npc/metropolice/vo/criminaltrespass63.wav")
ix.voice.Line("metrocop", "ACQUIRING", "Acquiring on visual.", "npc/metropolice/vo/acquiringonvisual.wav")
ix.voice.Line("metrocop", "ADMINISTER", "Administer.", "npc/metropolice/vo/administer.wav")
ix.voice.Line("metrocop", "AFFIRMATIVE", "Affirmative.", "npc/metropolice/vo/affirmative.wav")
ix.voice.Line("metrocop", "ALL UNITS MOVE", "All units, move in!", "npc/metropolice/vo/allunitsmovein.wav")
ix.voice.Line("metrocop", "AMPUTATE", "Amputate", "npc/metropolice/vo/amputate.wav")
ix.voice.Line("metrocop", "ANTICITIZEN", "Anti-citizen", "npc/metropolice/vo/anticitizen.wav")
ix.voice.Line("metrocop", "APPLY", "Apply", "npc/metropolice/vo/apply.wav")
ix.voice.Line("metrocop", "BACK ME UP", "Back me up, I'm out", "npc/metropolice/vo/backmeupImout.wav")
ix.voice.Line("metrocop", "BACKUP", "Backup", "npc/metropolice/vo/backup.wav")
ix.voice.Line("metrocop", "BLIP", "Catch that blip on the stabilization readout?", "npc/metropolice/vo/catchthatbliponstabilization.wav")
ix.voice.Line("metrocop", "BLOCK", "Block.", "npc/metropolice/vo/block.wav")
ix.voice.Line("metrocop", "BREAK COVER", "Break his cover!", "npc/metropolice/vo/breakhiscover.wav")
ix.voice.Line("metrocop", "CANAL", "Canal.", "npc/metropolice/vo/canal.wav")
ix.voice.Line("metrocop", "CANALBLOCK", "Canalblock", "npc/metropolice/vo/canalblock.wav")
ix.voice.Line("metrocop", "CAUTERIZE", "Cauterize.", "npc/metropolice/vo/cauterize.wav")
ix.voice.Line("metrocop", "CITIZEN", "Citizen.", "npc/metropolice/vo/citizen.wav")
ix.voice.Line("metrocop", "CONDEMNED", "Condemned zone", "npc/metropolice/vo/condemnedzone.wav")
ix.voice.Line("metrocop", "CONTROLSECTION", "Control-section", "npc/metropolice/vo/controlsection.wav")
ix.voice.Line("metrocop", "CONVERGING", "Converging.", "npc/metropolice/vo/converging.wav")
ix.voice.Line("metrocop", "COPY", "Copy.", "npc/metropolice/vo/copy.wav")
ix.voice.Line("metrocop", "DB COUNT", "DB count is...", "npc/metropolice/vo/dbcountis.wav")
ix.voice.Line("metrocop", "DEFENDER", "Defender!", "npc/metropolice/vo/defender.wav")
ix.voice.Line("metrocop", "DESERVICED AREA", "Deserviced area.", "npc/metropolice/vo/deservicedarea.wav")
ix.voice.Line("metrocop", "DESTROY COVER", "Destroy that cover!", "npc/metropolice/vo/destroythatcover.wav")
ix.voice.Line("metrocop", "DISMOUNTING HARDPOINT", "Dismounting hardpoint.", "npc/metropolice/vo/dismountinghardpoint.wav")
ix.voice.Line("metrocop", "DISTRIBUTION BLOCK", "Distribution-block", "npc/metropolice/vo/distributionblock.wav")
ix.voice.Line("metrocop", "DOCUMENT", "Document.", "npc/metropolice/vo/document.wav")
ix.voice.Line("metrocop", "DONT MOVE", "Don't move!", "npc/metropolice/vo/dontmove.wav")
ix.voice.Line("metrocop", "EXPIRED", "Expired.", "npc/metropolice/vo/expired.wav")
ix.voice.Line("metrocop", "EXPOSE TARGET", "Firing to expose target!", "npc/metropolice/vo/firingtoexposetarget.wav")
ix.voice.Line("metrocop", "EXTERNAL", "External jurisdiction.", "npc/metropolice/vo/externaljurisdiction.wav")
ix.voice.Line("metrocop", "FINAL VERDICT", "Final verdict administered.", "npc/metropolice/vo/finalverdictadministered.wav")
ix.voice.Line("metrocop", "FINAL WARNING", "Final warning", "npc/metropolice/vo/finalwarning.wav")
ix.voice.Line("metrocop", "FIRST WARNING", "First warning, move away", "npc/metropolice/vo/firstwarningmove.wav")
ix.voice.Line("metrocop", "FREE NECROTICS", "I have free necrotics", "npc/metropolice/vo/freenecrotics.wav")
ix.voice.Line("metrocop", "GET DOWN", "Get down!", "npc/metropolice/vo/getdown.wav")
ix.voice.Line("metrocop", "GET OUT", "Get out of here!", "npc/metropolice/vo/getoutofhere.wav")
ix.voice.Line("metrocop", "GO AGAIN", "PT, go again", "npc/metropolice/vo/ptgoagain.wav")
ix.voice.Line("metrocop", "GOING IN", "Cover me, I'm going in!", "npc/metropolice/vo/covermegoingin.wav")
ix.voice.Line("metrocop", "GRENADE", "Grenade!", "npc/metropolice/vo/grenade.wav")
ix.voice.Line("metrocop", "HAHA", "Hahaha", "npc/metropolice/vo/chuckle.wav")
ix.voice.Line("metrocop", "HARDPOINT SCANNING", "Hardpoint scanning.", "npc/metropolice/vo/hardpointscanning.wav")
ix.voice.Line("metrocop", "HELP", "Help!", "npc/metropolice/vo/help.wav")
ix.voice.Line("metrocop", "HERO", "Hero", "npc/metropolice/vo/hero.wav")
ix.voice.Line("metrocop", "HIGH PRIORITY", "High-priority region", "npc/metropolice/vo/highpriorityregion.wav")
ix.voice.Line("metrocop", "I SAID MOVE", "I said move along.", "npc/metropolice/vo/Isaidmovealong.wav")
ix.voice.Line("metrocop", "IN POSITION", "In position.", "npc/metropolice/vo/inposition.wav")
ix.voice.Line("metrocop", "INFECTION", "Infection", "npc/metropolice/vo/infection.wav")
ix.voice.Line("metrocop", "INFESTED", "Infested zone.", "npc/metropolice/vo/infestedzone.wav")
ix.voice.Line("metrocop", "INJECT", "Inject!", "npc/metropolice/vo/inject.wav")
ix.voice.Line("metrocop", "INOCULATE", "Inoculate.", "npc/metropolice/vo/innoculate.wav")
ix.voice.Line("metrocop", "INTERCEDE", "Intercede.", "npc/metropolice/vo/intercede.wav")
ix.voice.Line("metrocop", "INTERLOCK", "Interlock.", "npc/metropolice/vo/interlock.wav")
ix.voice.Line("metrocop", "INVESTIGATE", "Investigate.", "npc/metropolice/vo/investigate.wav")
ix.voice.Line("metrocop", "IS DOWN", "Is down!", "npc/metropolice/vo/isdown.wav")
ix.voice.Line("metrocop", "IS PASSIVE", "Is passive.", "npc/metropolice/vo/ispassive.wav")
ix.voice.Line("metrocop", "IS READY TO GO", "Is ready to go!", "npc/metropolice/vo/isreadytogo.wav")
ix.voice.Line("metrocop", "ISOLATE", "Isolate.", "npc/metropolice/vo/isolate.wav")
ix.voice.Line("metrocop", "STABJUR", "Stabilization-jurisdiction", "npc/metropolice/vo/stabilizationjurisdiction.wav")
ix.voice.Line("metrocop", "JURY", "Jury!", "npc/metropolice/vo/jury.wav")
ix.voice.Line("metrocop", "KEEP MOVING", "Keep moving.", "npc/metropolice/vo/keepmoving.wav")
ix.voice.Line("metrocop", "KING", "King", "npc/metropolice/vo/king.wav")
ix.voice.Line("metrocop", "LAST SEEN AT", "Hiding, last seen at range...", "npc/metropolice/vo/hidinglastseenatrange.wav")
ix.voice.Line("metrocop", "LINE", "Line", "npc/metropolice/vo/line.wav")
ix.voice.Line("metrocop", "LOCATION", "Location?", "npc/metropolice/vo/location.wav")
ix.voice.Line("metrocop", "LOCK POSITION", "All units, lock your position!", "npc/metropolice/vo/lockyourposition.wav")
ix.voice.Line("metrocop", "LOCK", "Lock!", "npc/metropolice/vo/lock.wav")
ix.voice.Line("metrocop", "LOOK OUT", "Look out!", "npc/metropolice/vo/lookout.wav")
ix.voice.Line("metrocop", "LOOSE PARASITICS", "Loose parasitics!", "npc/metropolice/vo/looseparasitics.wav")
ix.voice.Line("metrocop", "MALIGNANT", "Malignant", "npc/metropolice/vo/malignant.wav")
ix.voice.Line("metrocop", "MOVE ALONG", "Move along.", "npc/metropolice/vo/movealong.wav")
ix.voice.Line("metrocop", "MOVE BACK", "Move back, right now.", "npc/metropolice/vo/movebackrightnow.wav")
ix.voice.Line("metrocop", "MOVE IT", "Move it!", {"npc/metropolice/vo/moveit.wav", "npc/metropolice/vo/moveit2.wav"})
ix.voice.Line("metrocop", "MOVE", "Move.", "npc/metropolice/vo/move.wav")
ix.voice.Line("metrocop", "MOVING TO COVER", "Moving to cover!", "npc/metropolice/vo/movingtocover.wav")
ix.voice.Line("metrocop", "MOVING TO HARDPOINT", "Moving to hardpoint.", "npc/metropolice/vo/movingtohardpoint.wav")
ix.voice.Line("metrocop", "NECROTICS", "Necrotics!", "npc/metropolice/vo/necrotics.wav")
ix.voice.Line("metrocop", "NO CONTACT", "No contact.", "npc/metropolice/vo/nocontact.wav")
ix.voice.Line("metrocop", "NO VISUAL ON", "No visual on UPI at this time.", "npc/metropolice/vo/novisualonupi.wav")
ix.voice.Line("metrocop", "NONCITIZEN", "Noncitizen", "npc/metropolice/vo/noncitizen.wav")
ix.voice.Line("metrocop", "NONPATROL", "Non-patrol region", "npc/metropolice/vo/nonpatrolregion.wav")
ix.voice.Line("metrocop", "NONTAGGED VIROMES", "Non-tagged viromes here!", "npc/metropolice/vo/non-taggedviromeshere.wav")
ix.voice.Line("metrocop", "OUTLAND BIOTIC", "We got an outland biotic in here!", "npc/metropolice/vo/outlandbioticinhere.wav")
ix.voice.Line("metrocop", "OUTLAND ZONE", "Outland-zone", "npc/metropolice/vo/outlandzone.wav")
ix.voice.Line("metrocop", "PATROL", "Patrol!", "npc/metropolice/vo/patrol.wav")
ix.voice.Line("metrocop", "POSITION AT HARDPOINT", "In position at hardpoint.", "npc/metropolice/vo/inpositionathardpoint.wav")
ix.voice.Line("metrocop", "PRESERVE", "Preserve", "npc/metropolice/vo/preserve.wav")
ix.voice.Line("metrocop", "PRESSURE", "Pressure", "npc/metropolice/vo/pressure.wav")
ix.voice.Line("metrocop", "PRIORITY 1", "Confirm, priority-one sighted.", "npc/metropolice/vo/confirmpriority1sighted.wav")
ix.voice.Line("metrocop", "PRIORITY 2", "I have a priority-two anti-citizen here!", "npc/metropolice/vo/priority2anticitizenhere.wav")
ix.voice.Line("metrocop", "PRODUCTION BLOCK", "Production-block.", "npc/metropolice/vo/productionblock.wav")
ix.voice.Line("metrocop", "PROSECUTE", "Prosecute!", "npc/metropolice/vo/prosecute.wav")
ix.voice.Line("metrocop", "READY TO AMPUTATE", "Ready to amputate!", "npc/metropolice/vo/readytoamputate.wav")
ix.voice.Line("metrocop", "REPURPOSED", "Repurposed area.", "npc/metropolice/vo/repurposedarea.wav")
ix.voice.Line("metrocop", "RESIDENTIAL BLOCK", "Residential block.", "npc/metropolice/vo/residentialblock.wav")
ix.voice.Line("metrocop", "RESPONDING", "Responding.", "npc/metropolice/vo/responding2.wav")
ix.voice.Line("metrocop", "RESTRICT", "Restrict.", "npc/metropolice/vo/restrict.wav")
ix.voice.Line("metrocop", "RESTRICTED BLOCK", "Restricted block.", "npc/metropolice/vo/restrictedblock.wav")
ix.voice.Line("metrocop", "RESTRICTION ZONE", "Terminal restriction-zone", "npc/metropolice/vo/terminalrestrictionzone.wav")
ix.voice.Line("metrocop", "ROGER THAT", "Roger that.", "npc/metropolice/vo/rodgerthat.wav")
ix.voice.Line("metrocop", "ROLLER", "Roller", "npc/metropolice/vo/roller.wav")
ix.voice.Line("metrocop", "RUNNING", "He's running!", "npc/metropolice/vo/hesrunning.wav")
ix.voice.Line("metrocop", "SEARCH", "Search.", "npc/metropolice/vo/search.wav")
ix.voice.Line("metrocop", "SECOND WARNING", "This is your second warning.", "npc/metropolice/vo/thisisyoursecondwarning.wav")
ix.voice.Line("metrocop", "SECURE ADVANCE", "Assault-point secured, advance!", "npc/metropolice/vo/assaultpointsecureadvance.wav")
ix.voice.Line("metrocop", "SENTENCE", "Sentence delivered.", "npc/metropolice/vo/sentencedelivered.wav")
ix.voice.Line("metrocop", "SHIT", "Shit!", "npc/metropolice/vo/shit.wav")
ix.voice.Line("metrocop", "SHOTS FIRED", "Shots fired, hostile malignants here!", "npc/metropolice/vo/shotsfiredhostilemalignants.wav")
ix.voice.Line("metrocop", "SOCIOCIDE", "Sociocide.", "npc/metropolice/vo/sociocide.wav")
ix.voice.Line("metrocop", "SOCIOSTABLE", "We are socio-stable at this location.", "npc/metropolice/vo/wearesociostablethislocation.wav")
ix.voice.Line("metrocop", "STATIONBLOCK", "Stationblock.", "npc/metropolice/vo/stationblock.wav")
ix.voice.Line("metrocop", "STERILIZE", "Sterilize.", "npc/metropolice/vo/sterilize.wav")
ix.voice.Line("metrocop", "SUBJECT HIGH SPEED", "All units, be advised, subject is now high-speed!", "npc/metropolice/vo/subjectisnowhighspeed.wav")
ix.voice.Line("metrocop", "SUBJECT", "Subject!", "npc/metropolice/vo/subject.wav")
ix.voice.Line("metrocop", "SUSPEND", "Suspend.", "npc/metropolice/vo/suspend.wav")
ix.voice.Line("metrocop", "TAG BUG", "Tag one bug!", "npc/metropolice/vo/tagonebug.wav")
ix.voice.Line("metrocop", "TAG NECROTIC", "Tag one necrotic.", "npc/metropolice/vo/tagonenecrotic.wav")
ix.voice.Line("metrocop", "TAG PARASITIC", "Tag one parasitic.", "npc/metropolice/vo/tagoneparasitic.wav")
ix.voice.Line("metrocop", "TAKE A LOOK", "Going to take a look.", "npc/metropolice/vo/goingtotakealook.wav")
ix.voice.Line("metrocop", "TAKE COVER", "Take cover!", "npc/metropolice/vo/takecover.wav")
ix.voice.Line("metrocop", "TAP", "Tap", "npc/metropolice/vo/tap.wav")
ix.voice.Line("metrocop", "TEAM ADVANCE", "Team in position, advance.", "npc/metropolice/vo/teaminpositionadvance.wav")
ix.voice.Line("metrocop", "THAT'S A GRENADE", "That's a grenade!", "npc/metropolice/vo/thatsagrenade.wav")
ix.voice.Line("metrocop", "THERE HE IS", "There he is!", "npc/metropolice/vo/thereheis.wav")
ix.voice.Line("metrocop", "UP THERE", "He's up there!", "npc/metropolice/vo/hesupthere.wav")
ix.voice.Line("metrocop", "VACATE", "Vacate, citizen.", "npc/metropolice/vo/vacatecitizen.wav")
ix.voice.Line("metrocop", "TRANSITBLOCK", "Transit-block", "npc/metropolice/vo/transitblock.wav")
ix.voice.Line("metrocop", "XRAY", "XRay", "npc/metropolice/vo/xray.wav")
ix.voice.Line("metrocop", "YELLOW", "Yellow", "npc/metropolice/vo/yellow.wav")
ix.voice.Line("metrocop", "ZONE", "Zone", "npc/metropolice/vo/zone.wav")
ix.voice.Line("metrocop", "UNION", "Union", "npc/metropolice/vo/union.wav")
ix.voice.Line("metrocop", "WATCH IT", "Watch it!", "npc/metropolice/vo/watchit.wav")
ix.voice.Line("metrocop", "0", "0",   "npc/metropolice/vo/zero.wav")
ix.voice.Line("metrocop", "1", "1",   "npc/metropolice/vo/one.wav")
ix.voice.Line("metrocop", "10", "10", "npc/metropolice/vo/ten.wav")
ix.voice.Line("metrocop", "11", "11", "npc/metropolice/vo/eleven.wav")
ix.voice.Line("metrocop", "12", "12", "npc/metropolice/vo/twelve.wav")
ix.voice.Line("metrocop", "13", "13", "npc/metropolice/vo/thirteen.wav")
ix.voice.Line("metrocop", "14", "14", "npc/metropolice/vo/fourteen.wav")
ix.voice.Line("metrocop", "15", "15", "npc/metropolice/vo/fifteen.wav")
ix.voice.Line("metrocop", "16", "16", "npc/metropolice/vo/sixteen.wav")
ix.voice.Line("metrocop", "17", "17", "npc/metropolice/vo/seventeen.wav") 
ix.voice.Line("metrocop", "18", "18", "npc/metropolice/vo/eighteen.wav")
ix.voice.Line("metrocop", "19", "19", "npc/metropolice/vo/nineteen.wav")
ix.voice.Line("metrocop", "2", "2",   "npc/metropolice/vo/two.wav")
ix.voice.Line("metrocop", "20", "20", "npc/metropolice/vo/twenty.wav")
ix.voice.Line("metrocop", "3", "3",   "npc/metropolice/vo/three.wav")
ix.voice.Line("metrocop", "30", "30", "npc/metropolice/vo/thirty.wav")
ix.voice.Line("metrocop", "4", "4",   "npc/metropolice/vo/four.wav")
ix.voice.Line("metrocop", "40", "40", "npc/metropolice/vo/fourty.wav")
ix.voice.Line("metrocop", "5", "5",   "npc/metropolice/vo/five.wav")
ix.voice.Line("metrocop", "50", "50", "npc/metropolice/vo/fifty.wav")
ix.voice.Line("metrocop", "6", "6",   "npc/metropolice/vo/six.wav")
ix.voice.Line("metrocop", "60", "60", "npc/metropolice/vo/sixty.wav")
ix.voice.Line("metrocop", "7", "7",   "npc/metropolice/vo/seven.wav")
ix.voice.Line("metrocop", "70", "70", "npc/metropolice/vo/seventy.wav")
ix.voice.Line("metrocop", "8", "8",   "npc/metropolice/vo/eight.wav")
ix.voice.Line("metrocop", "80", "80", "npc/metropolice/vo/eighty.wav")
ix.voice.Line("metrocop", "9", "9",   "npc/metropolice/vo/nine.wav")
ix.voice.Line("metrocop", "90", "90", "npc/metropolice/vo/ninety.wav")
ix.voice.Line("metrocop", "100", "100","npc/metropolice/vo/onehundred.wav")
ix.voice.Line("metrocop", "200", "200","npc/metropolice/vo/twohundred.wav")
ix.voice.Line("metrocop", "300", "300","npc/metropolice/vo/threehundred.wav")
ix.voice.Line("metrocop", "QUICK", "Quick", "npc/metropolice/vo/quick.wav")
ix.voice.Line("metrocop", "SERVE", "Serve", "npc/metropolice/vo/serve.wav")
ix.voice.Line("metrocop", "WASTERIVER", "Wasteriver", "npc/metropolice/vo/wasteriver.wav")
ix.voice.Line("metrocop", "WORKFORCE INTAKE", "Workforce intake", "npc/metropolice/vo/workforceintake.wav")

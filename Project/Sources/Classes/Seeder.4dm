// Deterministic demonstration data: fixed random seed, fixed working date, history replayed through
// the real services. Every client, person, firm and building is fictional.
property state : Integer

Class constructor()
	This.state:=19741215

// Park–Miller generator: the same numbers on every machine.
Function random() : Real
	var $hi; $lo : Integer
	$hi:=This.state\127773
	$lo:=Mod(This.state; 127773)
	This.state:=(16807*$lo)-(2836*$hi)
	If (This.state<=0)
		This.state:=This.state+2147483647
	End if
	return This.state/2147483647

Function isEmpty() : Boolean
	return (ds.Property.all().length=0) && (ds.Client.all().length=0)

// Safe at every start: does nothing when the data file already holds records.
Function ensure() : Object
	If (Not(This.isEmpty()))
		return {success: True; seeded: False; message: ""}
	End if
	return This._run(This._seed)

// Replaces everything. The caller must have asked the user first.
Function reset() : Object
	return This._run(This._reset)

Function _run($work : 4D.Function) : Object
	var $r : Object
	This.state:=19741215
	$r:=cs.Db.me.atomic(This; $work; [])
	cs.Clock.me.release()
	return $r

Function _reset() : Object
	var $name : Text
	For each ($name; ["ApiLog"; "AuditEntry"; "IssuedDocument"; "BenchmarkBand"; "ClimateMonth"; "MeterReading"; "StockMovement"; "Reservation"; "ChangeOrder"; "Invoice"; "Commitment"; "Phase"; "Project"; "QuotationLine"; "Quotation"; "ScenarioMeasure"; "Scenario"; "MeasureMaterial"; "MeasurePrice"; "Measure"; "Material"; "EnergyPrice"; "Assessment"; "SurveyElement"; "Survey"; "Property"; "Contractor"; "Staff"; "Client"; "Counter"; "AppMeta"])
		cs.Db.me.require(ds[$name].all().drop().length=0; "The table "+$name+" could not be emptied.")
	End for each
	return This._seed()

Function ok($r : Object) : Object
	cs.Db.me.require($r.success; "Demonstration history: "+String($r.message))
	return $r

Function at($iso : Text)
	cs.Clock.me.pretend(cs.Fmt.me.fromIso($iso))

Function _table($class : Text; $fields : Collection; $rows : Collection)
	var $row : Collection
	var $o : Object
	var $i : Integer
	For each ($row; $rows)
		$o:={}
		For ($i; 0; $fields.length-1)
			$o[$fields[$i]]:=$row[$i]
		End for
		cs.Db.me.create($class; $o)
	End for each

Function prop($code : Text) : 4D.Entity
	return ds.Property.query("code = :1"; $code).first()

Function staff($code : Text) : Integer
	return ds.Staff.query("code = :1"; $code).first().ID

Function _seed() : Object
	This._reference()
	This._buildings()
	This._history()
	This._meters()
	cs.Clock.me.release()
	cs.Db.me.create("AppMeta"; {metaKey: "workingDate"; metaValue: "2026-12-15"})
	return {seeded: True; message: "Demonstration data created."}

Function _reference()
	This.at("2023-01-02")
	This._table("Staff"; ["code"; "name"; "role"; "approvalLimit"]; [["CMA"; "Claire Marchand"; "Director"; 250000]; ["TRO"; "Théo Rousset"; "Project manager"; 15000]; ["INA"; "Inès Aubry"; "Project manager"; 15000]; ["LPE"; "Lucas Perrin"; "Energy engineer"; 0]; ["SBO"; "Sonia Bonnard"; "Energy engineer"; 0]])
	This._table("Client"; ["code"; "name"; "contactName"; "email"; "phone"; "segment"; "city"]; [["HLR"; "Habitat Lumière du Rhône"; "Agnès Colin"; "a.colin@example.org"; "+33 0 00 00 01 01"; "Social housing"; "Lyon"]; ["CTV"; "Collectivité du Val Fleuri"; "Marc Teyssier"; "m.teyssier@example.org"; "+33 0 00 00 01 02"; "Public authority"; "Villeurbanne"]; ["FAL"; "Foncière Alpine Beauregard"; "Hélène Brun"; "h.brun@example.org"; "+33 0 00 00 01 03"; "Property fund"; "Grenoble"]; ["GSV"; "Groupe Santé Volcane"; "Dr Paul Chassaing"; "p.chassaing@example.org"; "+33 0 00 00 01 04"; "Health"; "Clermont-Ferrand"]; ["MAI"; "Maisons & Patrimoine Vernet"; "Louise Vernet"; "l.vernet@example.org"; "+33 0 00 00 01 05"; "Private owner"; "Annecy"]; ["HTC"; "Hôtels Terre Claire"; "Bruno Delmas"; "b.delmas@example.org"; "+33 0 00 00 01 06"; "Hospitality"; "Vichy"]])
	This._table("Contractor"; ["code"; "name"; "trade"; "city"; "contactName"; "rating"; "insuredUntil"; "maxParallel"]; [["ECH"; "Échafaudages Rhodaniens"; "Site works"; "Lyon"; "Karim Haddad"; 4.6; !2027-12-31!; 1]; ["ALP"; "Alpes Accès"; "Site works"; "Grenoble"; "Nadia Ferrand"; 4.2; !2027-12-31!; 2]; ["ISO"; "Iso-Façades Dauphiné"; "Insulation"; "Grenoble"; "Yves Clément"; 4.7; !2027-12-31!; 2]; ["LNV"; "Laine & Voûte"; "Insulation"; "Mâcon"; "Émilie Gros"; 4.4; !2027-12-31!; 2]; ["MEN"; "Menuiseries Bellerive"; "Joinery"; "Vichy"; "Didier Roche"; 4.5; !2027-12-31!; 2]; ["VTR"; "Vitrages du Lac"; "Joinery"; "Annecy"; "Sophie Mermet"; 4.1; !2027-12-31!; 1]; ["THM"; "Thermique Bressane"; "Building services"; "Bourg-en-Bresse"; "Olivier Janin"; 4.8; !2027-12-31!; 2]; ["ENR"; "Énergies Rhône-Alpes Pose"; "Building services"; "Valence"; "Fatou Diallo"; 4.3; !2027-12-31!; 2]; ["CTL"; "Contrôle & Mesure Lyonnais"; "Commissioning"; "Lyon"; "Pierre Astier"; 4.9; !2027-12-31!; 3]])
	This._table("EnergyPrice"; ["fuel"; "validFrom"; "pricePerKWh"; "co2PerKWh"; "primaryFactor"; "source"]; [["gas"; !2023-01-01!; 0.086; 0.227; 1; "Demonstration value"]; ["oil"; !2023-01-01!; 0.112; 0.324; 1; "Demonstration value"]; ["electricity"; !2023-01-01!; 0.185; 0.079; 2.3; "Demonstration value"]; ["district"; !2023-01-01!; 0.079; 0.11; 1; "Demonstration value"]; ["wood"; !2023-01-01!; 0.074; 0.03; 1; "Demonstration value"]; ["gas"; !2025-01-01!; 0.097; 0.227; 1; "Demonstration value"]; ["electricity"; !2025-01-01!; 0.198; 0.079; 2.3; "Demonstration value"]; ["oil"; !2026-01-01!; 0.121; 0.324; 1; "Demonstration value"]; ["electricity"; !2026-01-01!; 0.194; 0.079; 1.9; "Demonstration value"]; ["gas"; !2026-01-01!; 0.104; 0.227; 1; "Demonstration value"]])
	This._table("Material"; ["code"; "name"; "unit"; "stockQty"; "reorderLevel"; "unitCost"; "conductivity"; "embodiedCO2"]; [["WFB"; "Wood-fibre façade board 160 mm"; "m²"; 0; 400; 31; 0.038; -12]; ["CEL"; "Cellulose loft insulation"; "m²"; 0; 300; 14; 0.039; -4]; ["XPS"; "Cork floor panel 100 mm"; "m²"; 0; 150; 27; 0.04; -9]; ["TGU"; "Triple glazing unit"; "m²"; 0; 80; 210; 0.6; 68]; ["AIR"; "Airtightness membrane"; "m²"; 0; 600; 2.4; 0.17; 1]])
	This._table("Measure"; ["code"; "category"; "name"; "unit"; "effect"; "targetValue"; "fuel"; "lifeYears"; "upkeepPct"; "phaseSeq"; "seq"; "description"]; [\
		["WALL-EXT"; "Envelope"; "External wall insulation"; "m²"; "wall"; 0.19; ""; 40; 0; 2; 10; "160 mm wood fibre with lime render"]; \
		["WALL-INT"; "Envelope"; "Internal wall insulation"; "m²"; "wall"; 0.3; ""; 40; 0; 2; 11; "Keeps a protected façade unchanged"]; \
		["ROOF-INS"; "Envelope"; "Roof insulation"; "m²"; "roof"; 0.13; ""; 40; 0; 2; 20; "300 mm cellulose"]; \
		["FLOOR-INS"; "Envelope"; "Ground-floor insulation"; "m²"; "floor"; 0.26; ""; 40; 0; 2; 30; "Cork panels under the slab"]; \
		["WIN-DBL"; "Openings"; "Double-glazed windows"; "m²"; "window"; 1.3; ""; 30; 0.2; 3; 40; "Low-emissivity glazing in timber frames"]; \
		["WIN-TRI"; "Openings"; "Triple-glazed windows"; "m²"; "window"; 0.8; ""; 30; 0.2; 3; 41; "For cold or noisy sites"]; \
		["AIRTIGHT"; "Openings"; "Airtightness works"; "m²"; "air"; 0.4; ""; 30; 0; 3; 50; "Membranes, tapes and a pressure test"]; \
		["MVHR"; "Systems"; "Heat-recovery ventilation"; "m²"; "hrv"; 0.3; ""; 20; 1.5; 4; 60; "Balanced ventilation, 70 % net recovery"]; \
		["CONTROLS"; "Systems"; "Heating controls"; "m²"; "controls"; 0.92; ""; 15; 1; 4; 70; "Zoning, thermostats and night set-back"]; \
		["BOILER"; "Systems"; "Condensing gas boiler"; "kW"; "plant"; 0.94; "gas"; 20; 2; 4; 80; "Replaces an old boiler"]; \
		["HEATPUMP"; "Systems"; "Air-source heat pump"; "kW"; "plant"; 3.1; "electricity"; 18; 1.5; 4; 81; "Low-temperature operation"]; \
		["DISTRICT"; "Systems"; "District heating connection"; "kW"; "plant"; 0.97; "district"; 30; 0.5; 4; 82; "Where a network is available"]; \
		["PV"; "Systems"; "Rooftop solar"; "kWp"; "pv"; 1080; ""; 25; 1; 4; 90; "Self-consumption first"]])
	var $row : Collection
	var $m; $mat : 4D.Entity
	For each ($row; [["WALL-EXT"; 136]; ["WALL-INT"; 88]; ["ROOF-INS"; 58]; ["FLOOR-INS"; 52]; ["WIN-DBL"; 540]; ["WIN-TRI"; 690]; ["AIRTIGHT"; 13]; ["MVHR"; 56]; ["CONTROLS"; 8.5]; ["BOILER"; 230]; ["HEATPUMP"; 960]; ["DISTRICT"; 310]; ["PV"; 1420]])
		$m:=ds.Measure.query("code = :1"; $row[0]).first()
		cs.Db.me.create("MeasurePrice"; {measureID: $m.ID; validFrom: !2023-01-01!; unitCost: $row[1]})
		cs.Db.me.create("MeasurePrice"; {measureID: $m.ID; validFrom: !2026-01-01!; unitCost: Round($row[1]*($row[0]="PV" ? 0.92 : 1.05); 1)})
	End for each
	For each ($row; [["WALL-EXT"; "WFB"; 1.05]; ["ROOF-INS"; "CEL"; 1.03]; ["FLOOR-INS"; "XPS"; 1.04]; ["WIN-TRI"; "TGU"; 0.86]; ["AIRTIGHT"; "AIR"; 0.9]])
		$m:=ds.Measure.query("code = :1"; $row[0]).first()
		$mat:=ds.Material.query("code = :1"; $row[1]).first()
		cs.Db.me.create("MeasureMaterial"; {measureID: $m.ID; materialID: $mat.ID; qtyPerUnit: $row[2]})
	End for each
	For each ($row; [["WFB"; 2600]; ["CEL"; 1400]; ["XPS"; 600]; ["TGU"; 250]; ["AIR"; 5000]])
		This.ok(cs.StockService.me.receive(ds.Material.query("code = :1"; $row[0]).first().ID; $row[1]; "Opening stock"))
	End for each

Function _buildings()
	var $r : Collection
	For each ($r; [\
		["LYO-TIL"; "Résidence Les Tilleuls"; "HLR"; "Avenue Lacassagne"; "Lyon"; "69003"; 45.7498; 4.8772; "Apartments"; 1964; 2400; 5; 2.7; 96; 2380]; \
		["VIL-ECO"; "École du Vieux Moulin"; "CTV"; "Cours Émile Zola"; "Villeurbanne"; "69100"; 45.7694; 4.8788; "School"; 1972; 1850; 2; 3.2; 240; 2380]; \
		["GRE-BEL"; "Immeuble Belledonne"; "FAL"; "Cours Jean Jaurès"; "Grenoble"; "38000"; 45.1838; 5.7168; "Apartments"; 1958; 3100; 7; 2.7; 118; 2520]; \
		["ANN-LAC"; "Maison du Lac"; "MAI"; "Rue Carnot"; "Annecy"; "74000"; 45.9018; 6.1262; "House"; 1910; 320; 3; 3; 6; 2790]; \
		["CHA-ATE"; "Ateliers de la Leysse"; "FAL"; "Quai de la Rize"; "Chambéry"; "73000"; 45.5667; 5.9266; "Offices"; 1948; 980; 2; 3.4; 52; 2610]; \
		["STE-MAN"; "Manufacture des Rubans"; "FAL"; "Rue de la Badouillère"; "Saint-Étienne"; "42000"; 45.4334; 4.3936; "Offices"; 1925; 2750; 4; 3.6; 160; 2740]; \
		["VAL-MED"; "Médiathèque des Remparts"; "CTV"; "Avenue Victor Hugo"; "Valence"; "26000"; 44.9281; 4.8921; "Library"; 1983; 1400; 2; 3.8; 80; 2180]; \
		["CLF-CLI"; "Clinique des Volcans"; "GSV"; "Boulevard Gergovia"; "Clermont-Ferrand"; "63000"; 45.7709; 3.0868; "Clinic"; 1979; 3600; 4; 3.1; 210; 2590]; \
		["DIJ-HAL"; "Halle aux Grains"; "CTV"; "Rue Monge"; "Dijon"; "21000"; 47.3203; 5.0355; "Market hall"; 1889; 1250; 1; 6.5; 60; 2700]; \
		["BES-DOU"; "Résidence du Doubs"; "HLR"; "Rue de Dole"; "Besançon"; "25000"; 47.2339; 6.0045; "Apartments"; 1971; 2900; 6; 2.6; 104; 2830]; \
		["MAC-VIG"; "Domaine des Vignes"; "HTC"; "Rue de Lyon"; "Mâcon"; "71000"; 46.2977; 4.8262; "Hotel"; 1898; 860; 3; 3.1; 40; 2560]; \
		["BOU-MAI"; "Annexe de la Mairie"; "CTV"; "Boulevard de Brou"; "Bourg-en-Bresse"; "01000"; 46.2003; 5.2335; "Offices"; 1934; 740; 3; 3.3; 36; 2620]; \
		["ROA-FIL"; "La Filature"; "FAL"; "Rue Mulsant"; "Roanne"; "42300"; 46.0351; 4.0772; "Offices"; 1906; 4200; 4; 4; 230; 2610]; \
		["VIC-THE"; "Hôtel des Thermes"; "HTC"; "Rue Lucas"; "Vichy"; "03200"; 46.1247; 3.4214; "Hotel"; 1922; 2600; 5; 3.2; 130; 2570]])
		cs.Db.me.create("Property"; {code: $r[0]; name: $r[1]; clientID: ds.Client.query("code = :1"; $r[2]).first().ID; address: $r[3]; city: $r[4]; postcode: $r[5]; country: "France"; latitude: $r[6]; longitude: $r[7]; buildingType: $r[8]; yearBuilt: $r[9]; floorArea: $r[10]; storeys: $r[11]; storeyHeight: $r[12]; occupants: $r[13]; hdd: $r[14]; hddSource: "Demonstration estimate"; geoSource: "Demonstration estimate"})
	End for each

// Plans, records and completes one visit. $u: [wall; window; roof; floor]
Function survey($code : Text; $engineer : Text; $on : Text; $u : Collection; $air : Real; $system : Text; $fuel : Text; $eff : Real; $complete : Boolean; $notes : Text) : Integer
	var $p : 4D.Entity:=This.prop($code)
	var $id : Integer
	var $g; $rows : Object
	var $data : Object
	var $e : 4D.Entity
	var $list : Collection:=[]
	This.at($on)
	$id:=This.ok(cs.SurveyService.me.schedule({propertyID: $p.ID; engineerID: This.staff($engineer); on: cs.Fmt.me.fromIso($on)})).surveyID
	$g:=cs.SurveyService.me.geometry($p)
	ds.SurveyElement.query("surveyID = :1"; $id).drop()
	cs.Db.me.create("SurveyElement"; {surveyID: $id; kind: "wall"; label: "Street façade"; area: Round($g.wall*0.45; 0); uValue: $u[0]; condition: 3; remark: "Render cracked at pipes"})
	cs.Db.me.create("SurveyElement"; {surveyID: $id; kind: "wall"; label: "Courtyard and gables"; area: Round($g.wall*0.55; 0); uValue: Round($u[0]*1.1; 2); condition: 2; remark: "No insulation found"})
	cs.Db.me.create("SurveyElement"; {surveyID: $id; kind: "window"; label: "Windows"; area: $g.window; uValue: $u[1]; condition: $u[1]>3 ? 2 : 3; remark: $u[1]>3 ? "Single glazing, worn seals" : "Early double glazing"})
	cs.Db.me.create("SurveyElement"; {surveyID: $id; kind: "roof"; label: "Roof"; area: $g.roof; uValue: $u[2]; condition: 3; remark: "Thin insulation, uneven"})
	cs.Db.me.create("SurveyElement"; {surveyID: $id; kind: "floor"; label: "Ground floor"; area: $g.floor; uValue: $u[3]; condition: 4; remark: "Slab over cellar"})
	For each ($e; ds.SurveyElement.query("surveyID = :1"; $id))
		$list.push({ID: $e.ID; area: $e.area; uValue: $e.uValue; condition: $e.condition})
	End for each
	$data:={airChange: $air; fuel: $fuel; heatingSystem: $system; efficiency: $eff; notes: $notes; elements: $list}
	This.ok(cs.SurveyService.me.record($id; $data; $complete))
	If ($complete)
		cs.Clock.me.pretend(cs.Fmt.me.fromIso($on)+14)
		This.ok(cs.SurveyService.me.assess($id))
	End if
	return $id

Function scenario($code : Text; $name : Text; $codes : Collection) : Integer
	return This.ok(cs.ScenarioService.me.create(This.prop($code).ID; $name; $codes)).scenarioID

Function quote($scenarioID : Integer; $on : Text) : Integer
	var $id : Integer
	This.at($on)
	$id:=This.ok(cs.QuoteService.me.create($scenarioID)).quotationID
	This.ok(cs.QuoteService.me.issue($id))
	return $id

// Accepts an offer and works through $finish phases, then opens the next one when $openNext.
Function works($quotationID : Integer; $on : Text; $manager : Text; $firms : Collection; $finish : Integer; $openNext : Boolean) : 4D.Entity
	var $p; $ph; $c; $firm; $res : 4D.Entity
	var $svc : cs.ProjectService:=cs.ProjectService.me
	var $n; $id; $inv : Integer
	var $share : Real
	This.at($on)
	$p:=ds.Project.get(This.ok(cs.QuoteService.me.accept($quotationID; This.staff($manager))).projectID)
	For each ($ph; $p.phases.orderBy("seq"))
		$n+=1
		If ($firms.length>=$n)
			$firm:=ds.Contractor.query("code = :1"; $firms[($n-1)]).first()
			$share:=0.88+(This.random()*0.08)
			This.ok($svc.commit({phaseID: $ph.ID; contractorID: $firm.ID; amount: Round($ph.budget*$share; -1)}))
		End if
	End for each
	$n:=0
	For each ($ph; $p.phases.orderBy("seq"))
		$n+=1
		$ph.reload()
		If (($n<=$finish) || ($openNext && ($n=($finish+1))))
			For each ($res; $ph.reservations.query("status = :1"; "short"))
				cs.Clock.me.pretend($ph.plannedStart-4)
				This.ok(cs.StockService.me.receive($res.materialID; (Int($res.quantity/250)+1)*250; "Delivery for "+$p.number))
			End for each
			cs.Clock.me.pretend($ph.plannedStart+Int(This.random()*3))
			This.ok($svc.startPhase($ph.ID))
			$c:=$ph.commitments.first()
			cs.Clock.me.pretend($ph.plannedStart+((($ph.plannedEnd-$ph.plannedStart)\2)+1))
			If (($c#Null) && (cs.Clock.me.today()<=!2026-12-15!))
				$inv:=This.ok($svc.invoice({commitmentID: $c.ID; reference: "F-"+Substring($p.number; 5; 4)+"-"+String($c.ID*7+100); amount: Round($c.amount*0.45; 2)})).invoiceID
				This.ok($svc.approveInvoice($inv))
			End if
		End if
		If ($n<=$finish)
			$ph.reload()
			cs.Clock.me.pretend($ph.plannedEnd-Int(This.random()*3))
			$inv:=This.ok($svc.invoice({commitmentID: $c.ID; reference: "F-"+Substring($p.number; 5; 4)+"-"+String($c.ID*7+103); amount: Round($c.amount-Round($c.amount*0.45; 2); 2)})).invoiceID
			This.ok($svc.approveInvoice($inv))
			This.ok($svc.completePhase($ph.ID))
		End if
	End for each
	$p.reload()
	return $p

Function change($p : 4D.Entity; $seq : Integer; $on : Text; $title : Text; $reason : Text; $cost : Real; $client : Real; $days : Integer) : Integer
	This.at($on)
	return This.ok(cs.ProjectService.me.raiseChange({phaseID: $p.phases.query("seq = :1"; $seq).first().ID; title: $title; reason: $reason; costImpact: $cost; clientImpact: $client; daysImpact: $days})).changeID

Function _history()
	var $s; $q; $i; $c : Integer
	var $p; $ph; $co : 4D.Entity
	var $svc : cs.ProjectService:=cs.ProjectService.me
	// Grenoble: finished, performs as promised
	This.survey("GRE-BEL"; "LPE"; "2024-01-16"; [1.5; 3.4; 1.1; 1]; 0.85; "Oil boiler, 1991"; "oil"; 0.78; True; "Residents report cold corners on the north gable.")
	This.scenario("GRE-BEL"; "Fabric first"; ["WALL-EXT"; "ROOF-INS"; "WIN-DBL"])
	$s:=This.scenario("GRE-BEL"; "Deep retrofit"; ["WALL-EXT"; "ROOF-INS"; "WIN-DBL"; "AIRTIGHT"; "MVHR"; "HEATPUMP"])
	$q:=This.quote($s; "2024-02-20")
	This.works($q; "2024-03-18"; "TRO"; ["ECH"; "ISO"; "MEN"; "THM"; "CTL"]; 5; False)
	// Mâcon: finished, slightly better than promised
	This.survey("MAC-VIG"; "SBO"; "2024-03-05"; [1.8; 3.9; 1.4; 1.1]; 1; "Oil boiler, 1987"; "oil"; 0.74; True; "Stone walls to stay visible in the street.")
	$s:=This.scenario("MAC-VIG"; "Heritage comfort"; ["WALL-INT"; "ROOF-INS"; "WIN-TRI"; "AIRTIGHT"; "MVHR"; "HEATPUMP"])
	$q:=This.quote($s; "2024-04-10")
	This.works($q; "2024-05-06"; "INA"; ["ALP"; "LNV"; "MEN"; "THM"; "CTL"]; 5; False)
	// Roanne: assessed twice
	This.survey("ROA-FIL"; "LPE"; "2024-05-14"; [1.7; 4.2; 1.5; 1]; 1.1; "Gas boiler, 1989"; "gas"; 0.76; True; "Large mill windows.")
	// Chambéry: finished, uses more than promised
	This.survey("CHA-ATE"; "SBO"; "2024-09-10"; [1.6; 3.6; 1.7; 1.2]; 0.95; "Gas boiler, 1995"; "gas"; 0.79; True; "Workshop converted to offices in 1999.")
	$s:=This.scenario("CHA-ATE"; "All-electric offices"; ["WALL-EXT"; "ROOF-INS"; "WIN-DBL"; "AIRTIGHT"; "MVHR"; "HEATPUMP"; "PV"])
	$q:=This.quote($s; "2024-10-08")
	$p:=This.works($q; "2024-11-04"; "TRO"; ["ALP"; "ISO"; "MEN"; "ENR"; "CTL"]; 5; False)
	// Vichy: offer declined
	This.survey("VIC-THE"; "LPE"; "2025-02-11"; [1.5; 3.8; 1.2; 1]; 1; "Gas boiler, 2001"; "gas"; 0.83; True; "Hotel stays open during the works.")
	$s:=This.scenario("VIC-THE"; "Phased comfort"; ["ROOF-INS"; "WIN-DBL"; "CONTROLS"; "BOILER"])
	$q:=This.quote($s; "2025-03-12")
	This.at("2025-04-15")
	This.ok(cs.QuoteService.me.decline($q; "Client postpones investment to 2027"))
	// Besançon: offer expired
	This.survey("BES-DOU"; "SBO"; "2025-10-07"; [1.3; 3; 0.9; 1.1]; 0.75; "Oil boiler, 1998"; "oil"; 0.8; True; "Balconies form cold bridges.")
	$s:=This.scenario("BES-DOU"; "Leave oil behind"; ["WALL-EXT"; "ROOF-INS"; "DISTRICT"; "CONTROLS"])
	This.scenario("BES-DOU"; "Boiler swap only"; ["BOILER"; "CONTROLS"])
	$q:=This.quote($s; "2025-11-18")
	This.at("2026-02-02")
	cs.QuoteService.me.expire()
	// Roanne: second visit after partial roof repairs
	This.survey("ROA-FIL"; "LPE"; "2026-02-17"; [1.7; 4.2; 0.9; 1]; 1; "Gas boiler, 1989"; "gas"; 0.75; True; "Roof repaired and partly insulated in 2025.")
	This.scenario("ROA-FIL"; "Mill windows"; ["WIN-TRI"; "AIRTIGHT"; "MVHR"])
	This.scenario("ROA-FIL"; "Full conversion"; ["WALL-INT"; "ROOF-INS"; "FLOOR-INS"; "WIN-TRI"; "AIRTIGHT"; "MVHR"; "HEATPUMP"; "PV"])
	// Villeurbanne: on site, one phase late, a change to decide
	This.survey("VIL-ECO"; "SBO"; "2026-04-14"; [1.6; 3.5; 1.4; 1.1]; 0.9; "Gas boiler, 1996"; "gas"; 0.8; True; "Works must respect school holidays.")
	This.scenario("VIL-ECO"; "Summer works"; ["ROOF-INS"; "WIN-DBL"; "CONTROLS"])
	$s:=This.scenario("VIL-ECO"; "Net-zero-ready school"; ["WALL-EXT"; "ROOF-INS"; "WIN-DBL"; "AIRTIGHT"; "MVHR"; "HEATPUMP"; "PV"])
	$q:=This.quote($s; "2026-06-09")
	$p:=This.works($q; "2026-07-20"; "INA"; ["ECH"; "ISO"; "MEN"; "THM"]; 2; True)
	$c:=This.change($p; 3; "2026-10-30"; "Asbestos in window putty"; "Found during removal of the first frames"; 11800; 13900; 14)
	This.at("2026-11-03")
	This.ok($svc.approveChange($c; This.staff("INA")))
	This.change($p; 4; "2026-12-08"; "Larger plant room"; "Heat pump needs a wider maintenance access"; 21500; 24800; 7)
	// Clermont-Ferrand: accepted, waiting for material
	This.survey("CLF-CLI"; "LPE"; "2026-08-25"; [1.1; 3.1; 0.8; 0.9]; 1.2; "Gas boiler, 2004"; "gas"; 0.84; True; "Clinic wards stay in use.")
	$s:=This.scenario("CLF-CLI"; "Clinic in use"; ["WALL-EXT"; "ROOF-INS"; "WIN-TRI"; "AIRTIGHT"; "MVHR"; "DISTRICT"])
	This.scenario("CLF-CLI"; "Quick wins"; ["ROOF-INS"; "CONTROLS"])
	$q:=This.quote($s; "2026-10-13")
	This.at("2026-11-26")
	This.ok(cs.StockService.me.receive(ds.Material.query("code = :1"; "WFB").first().ID; 1500; "Winter delivery"))
	This.ok(cs.StockService.me.receive(ds.Material.query("code = :1"; "CEL").first().ID; 1000; "Winter delivery"))
	This.ok(cs.StockService.me.receive(ds.Material.query("code = :1"; "AIR").first().ID; 4000; "Winter delivery"))
	$p:=This.works($q; "2026-12-03"; "TRO"; ["ECH"; "LNV"]; 0; False)
	// Bourg-en-Bresse: on site
	This.survey("BOU-MAI"; "SBO"; "2026-07-07"; [1.7; 3.7; 1.3; 1.1]; 0.95; "Gas boiler, 1993"; "gas"; 0.78; True; "Listed street façade.")
	$s:=This.scenario("BOU-MAI"; "Listed façade"; ["WALL-INT"; "ROOF-INS"; "WIN-DBL"; "AIRTIGHT"; "MVHR"; "HEATPUMP"])
	$q:=This.quote($s; "2026-08-18")
	$p:=This.works($q; "2026-09-29"; "INA"; ["ALP"; "LNV"; "VTR"; "THM"]; 2; True)
	$co:=$p.commitments.query("contractor.code = :1"; "VTR").first()
	This.at("2026-12-11")
	This.ok($svc.invoice({commitmentID: $co.ID; reference: "VL-2026-318"; amount: Round($co.amount*0.4; 2)}))
	// Annecy: offer about to end, two versions
	This.survey("ANN-LAC"; "LPE"; "2026-09-08"; [1.6; 3.9; 1.5; 1.1]; 0.95; "Gas boiler, 1990"; "gas"; 0.77; True; "Owner wants to keep the shutters.")
	$s:=This.scenario("ANN-LAC"; "Family home for 50 years"; ["WALL-EXT"; "ROOF-INS"; "WIN-TRI"; "AIRTIGHT"; "MVHR"; "HEATPUMP"; "PV"])
	This.scenario("ANN-LAC"; "Windows and boiler"; ["WIN-DBL"; "BOILER"])
	This.quote($s; "2026-10-02")
	This.quote($s; "2026-10-28")
	// Saint-Étienne: modelled, not quoted
	This.survey("STE-MAN"; "SBO"; "2026-10-20"; [1.5; 4; 1.3; 1]; 1; "Gas boiler, 1997"; "gas"; 0.81; True; "Brick façade of historic interest.")
	This.scenario("STE-MAN"; "Protect the brick"; ["WALL-INT"; "ROOF-INS"; "WIN-DBL"; "CONTROLS"])
	This.scenario("STE-MAN"; "Heat network"; ["ROOF-INS"; "WIN-DBL"; "AIRTIGHT"; "DISTRICT"; "CONTROLS"])
	This.scenario("STE-MAN"; "Deep retrofit"; ["WALL-INT"; "ROOF-INS"; "FLOOR-INS"; "WIN-TRI"; "AIRTIGHT"; "MVHR"; "HEATPUMP"; "PV"])
	// Valence: assessed only
	This.survey("VAL-MED"; "LPE"; "2026-11-03"; [0.8; 2.9; 0.6; 0.8]; 0.8; "District heating"; "district"; 0.95; True; "Reading room overheats in summer.")
	// Dijon: visit overdue
	This.at("2026-11-20")
	This.ok(cs.SurveyService.me.schedule({propertyID: This.prop("DIJ-HAL").ID; engineerID: This.staff("SBO"); on: !2026-12-09!}))
	// Lyon: survey under way, start of the guided tour
	This.survey("LYO-TIL"; "LPE"; "2026-12-14"; [1.6; 3.4; 1.3; 1]; 0.85; "Gas boiler, 1992"; "gas"; 0.79; False; "Thermal images taken before sunrise. Cold bridges at every floor slab.")
	// one firm forgot to renew its cover
	$co:=ds.Contractor.query("code = :1"; "VTR").first()
	$co.insuredUntil:=!2026-12-20!
	cs.Db.me.save($co)

// Monthly meters. Weather varies by ±10 %, use by ±4 %; the factor sets how well a building performs.
Function _meters()
	var $p; $a; $w : 4D.Entity
	var $share : Collection:=[0.185; 0.155; 0.13; 0.085; 0.035; 0.005; 0; 0; 0.02; 0.075; 0.135; 0.175]
	var $factor : Object:=New object("GRE-BEL"; 1.02; "CHA-ATE"; 1.23; "MAC-VIG"; 0.96)
	var $res; $before; $after; $ev : Object
	var $period; $last : Text
	var $hdd; $k; $year : Real
	var $code : Text
	For each ($p; ds.Property.all().orderBy("ID"))
		$a:=$p.assessments.orderBy("version").first()
		If ($a#Null)
			$w:=$p.projects.query("status = :1"; "completed").first()
			$before:=$a.results
			$year:=$a.hdd
			$after:=Null
			$last:="9999-12"
			If ($w#Null)
				$after:=cs.ScenarioService.me.evaluate($w.quotation.scenario).after
				$last:=cs.Fmt.me.period($w.completedOn)
			End if
			$code:=$p.code
			$k:=$factor[$code]=Null ? 1 : $factor[$code]
			$period:=$w=Null ? "2025-01" : "2023-06"
			While ($period<="2026-11")
				$hdd:=Round($year*$share[(Num(Substring($period; 6; 2))-1)]*(0.9+(This.random()*0.2)); 0)
				$res:=$period>$last ? $after : $before
				cs.Db.me.create("MeterReading"; {propertyID: $p.ID; period: $period; dedupeKey: String($p.ID)+"|"+$period; hdd: $hdd; source: "Demonstration meter"; kWh: Round(cs.EnergyModel.me.month($res; $year; $hdd)*($period>$last ? $k : 1.03)*(0.96+(This.random()*0.08)); 0)})
				$period:=cs.Fmt.me.nextPeriod($period)
			End while
		End if
	End for each

// The single door to the network. Every request leaves a provenance row in ApiLog.
Class constructor()

Function getJSON($service : Text; $url : Text) : Object
	var $request : 4D.HTTPRequest
	var $status : Integer
	var $body : Variant
	var $why : Text
	If (($service="nominatim") && (Storage.net#Null))
		// usage policy: at most one request per second
		If (Abs(Milliseconds-Storage.net.last)<1100)
			DELAY PROCESS(Current process; 66)
		End if
	End if
	Try
		$request:=4D.HTTPRequest.new($url; {timeout: 15; headers: New object("User-Agent"; "Retrofit-Demo/1.0 (4D desktop sample application)"; "Accept"; "application/json")})
		$request.wait(20)
		If ($request.response#Null)
			$status:=$request.response.status
			$body:=$request.response.body
			If (Value type($body)=Is text)
				$body:=JSON Parse($body)
			End if
		End if
		Case of
			: ($request.response=Null)
				$why:="No response from "+$service+". Check the network connection."
			: ($status#200)
				$why:=$service+" answered with HTTP status "+String($status)+"."
		End case
	Catch
		$why:="Could not reach "+$service+": "+cs.Db.me.why()
	End try
	Use (Storage)
		Storage.net:=New shared object("last"; Milliseconds)
	End use
	cs.Db.me.create("ApiLog"; {service: $service; url: $url; fetchedAt: Timestamp; httpStatus: $status; success: ($why=""); detail: Substring($why; 1; 250)})
	return {success: $why=""; message: $why; status: $status; body: $body}

<cfscript>
/*
ATTRIBUTES:

@name (optional string): The base name of the resulting file, not including the hash to be appended before the file extension.
@type (string): The file type of the file. Required if not able to determine from the name.
@file (optional string): The name of the file (relative to the serve.cfm custom tag file) to include.
@folder (optional string): The folder to use for FileServer if FileServer isn't instantiated separately.
@subfolder (optional string): The subfolder in which to place the file for this instance for cf_serve.
@str (optional string): The string of the code to be included. You may use the nested content for this instead.
@action (optional string):
	"head": places output in the HTML <head>
	"inline":Places output directly in place.
	(if not provided, uses default based on type)
	"deferred":Outputs in deferred outputs (see "defer" attribute)
@defer (optional boolean="false"): Indicates code should not be output until <cf_serve action="deferred"> (make sure you have one!)
	This is to work around <cfcontent reset="yes"> bug that causes it to obliterate anything put in the head before it is called.

EXAMPLES:

//Creates a JavaScript file that starts with "banana" and ends with "js" and serves from the <head>
<cf_serve name="banana.js">console.log('Hello from cf_serve.');</cf_serve>

//Creates a JavaScript file that starts with "banana" and ends with "js" and serves from the <head>
<cf_serve name="banana" type="js">console.log('Hello from cf_serve.');</cf_serve>

//Creates a JavaScript file and serves from the <head>
<cf_serve type="js">console.log('Hello from cf_serve.');</cf_serve>

//Creates a JavaScript file and serves from the <head>
<cf_serve type="js" str="console.log('Hello from cf_serve.');">

//Creates a JavaScript file in the "myfolder" that starts with "banana" and serves from the <head>
<cf_serve name="myfolder/banana" type="js">console.log('Hello from cf_serve.')</cf_serve>

//Creates a JavaScript file in the "myfolder" and serves from the <head>
<cf_serve name="myfolder/" type="js">console.log('Hello from cf_serve.')</cf_serve>

//Creates a JavaScript file in the "myfolder" and serves directly from wherver the code is called
<cf_serve type="js" action="inline">console.log('Hello from cf_serve.')</cf_serve>

//Serve up an existing file with a unique name
<cf_serve include="/lib/navigate.js">

*/
if ( NOT StructKeyExists(request,"cf_serve") ) {
	request["cf_serve"] = {
		"aDeferrals":[],
		"hasDeferred":false,
		"sHashes":{}
	};
}
Variables.MethodArgs = "str,type,name,compress,atts";
Variables.OtherTagAtts = "file,include,action,defer,folder,subfolder,useLocalizedUrls";
Variables.ActionValues = "head,inline,deferred";
Variables.isDeferring = ( StructKeyExists(Attributes,"action") AND Attributes["action"] EQ "deferred" );
Variables.hasManualNameAtt = StructKeyHasLen(Attributes,"name");

//Take action on end tag or if none exists
if ( ThisTag.executionMode IS "End" OR NOT ThisTag.hasEndTag ) {

	//TODO: Better attribute name
	if ( NOT StructKeyExists(Attributes,"useLocalizedUrls")  ) {
		Attributes["useLocalizedUrls"] = true;
	}

	if ( NOT StructKeyHasLen(Attributes,"subfolder")  ) {
		Attributes["subfolder"] = getDefaultFolder();
	}

	if ( StructKeyHasLen(Attributes,"file")  ) {
		
		//Use file as name if no name provided
		if ( NOT Variables.hasManualNameAtt ) {
			Attributes["name"] = Attributes.file;
		}

		//Get string from file
		if ( NOT StructKeyExists(Attributes,"str") ) {
			Attributes["str"] = savecontent {
				include Attributes["file"];
			}
		}

	}

	if ( StructKeyHasLen(Attributes,"include")  ) {

		//Use file as name if no name provided
		if ( NOT Variables.hasManualNameAtt ) {
			Attributes["name"] = Attributes.include;
		}

		//Get string from file
		if ( NOT StructKeyExists(Attributes,"str") ) {
			Attributes["str"] = getIncludedFileContents(Attributes["include"]);
		}

	}

	if ( NOT StructKeyExists(Attributes,"name") ) {
		Attributes["name"] = "";
	}

	//Add folder for custom tag to name if it came from the "name" attribute itself
	if ( Variables.hasManualNameAtt ) {
		Attributes["name"] = Attributes["subfolder"] & "/" & Attributes["name"];
	}

	//Get the type from the name if it isn't provided (or throw an exception if unable to get it)
	if (
		NOT (
			Variables.isDeferring
			OR
			StructKeyHasLen(Attributes,"type")
		)
	) {
		if ( StructKeyHasLen(Attributes,"name") ) {
			Attributes["type"] = ListLast(Attributes["name"],".");
		} else {
			throw("The required parameter Attributes.type was not provided.")
		}
	}
	
	//Ensure we have a "str" attribute.
	if ( NOT StructKeyExists(Attributes,"str") ) {
		Attributes["str"] = "";
	}

	//Ensure we have a "defer" attribute.
	if (
		NOT (
			StructKeyExists(Attributes,"defer")
			AND
			isBoolean(Attributes["defer"])
		)
	) {
		Attributes["defer"] = false;
	}

	//If GeneratedContent exists (between the tags), that should be served up.
	if (
		StructKeyExists(ThisTag,"GeneratedContent")
		AND
		Len(Trim(ThisTag.GeneratedContent))
	) {
		
		Attributes["str"] &= Trim(ThisTag.GeneratedContent);

		ThisTag.GeneratedContent = "";

	}

	//Load FileServer if this tag will use it
	if (
		Len(Trim(Attributes["str"]))
		OR
		Variables.isDeferring
	) {

		loadFileServer();

	}

	//Only take action if we have a string to use
	if ( Len(Trim(Attributes["str"])) ) {

		if ( Attributes["type"] EQ "css" AND Attributes["useLocalizedUrls"] ) {
			Attributes["str"] = convertCSS(Attributes["str"]);
		}

		Variables.hashed = Variables.FileServer.getHash(Attributes["str"],Attributes["type"]);

		serveString();

	}

	//Run Deferrals
	if ( Variables.isDeferring ) {
		//Run Deferrals
		runDeferrals();
	}

}

// *** UDFS ***
public function serveString() {
	var sArgs = StructCopyKeys(
		StructCopyExceptKeys(Attributes,Variables.OtherTagAtts),
		Variables.MethodArgs
	);
	var sTypes = Variables.FileServer.getTypes();
	var sType = sTypes[Attributes.type];

	//If action Attribute isn't provided then get the default from the type.
	if (
		NOT
		(
			StructKeyExists(Attributes,"action")
			AND
			ListFindNoCase(Variables.ActionValues,Attributes["action"])
		)
	) {
		if ( sType["Default_inHead"] ) {
			Attributes["action"] = "head";
		} else {
			Attributes["action"] = "inline";
		}
	}

	//Get extra attributes for output from extra attributes from this element.
	if ( NOT StructKeyExists(sArgs,"atts") ) {
		sArgs["atts"] = {};
	}
	//Attributes for output are keys not used by the method or elsewhere in this tag.
	StructAppend(
		sArgs["atts"],
		StructCopyExceptKeys(
			Attributes,
			"#Variables.MethodArgs#,#Variables.OtherTagAtts#"
		),
		false
	);

	loadFileServer();

	//Defer output if indicated AND if deferral hasn't already run.
	if ( Attributes["defer"] AND NOT request["cf_serve"]["hasDeferred"] ) {
		
		ArrayAppend(
			request["cf_serve"]["aDeferrals"],
			{
				"Attributes":Attributes,
				"sArgs":sArgs,
				"hashed":Variables.hashed
			}
		);
		
	} else {
		
		serveOutput(
			(Attributes["action"] IS "head"),
			sArgs,
			Variables.hashed
		);

	}

}

public function loadFileServer() {
	var sArgs = StructCopyKeys(Attributes,"Folder");

	//Use FileMgr if available
	loadService(
		name="FileMgr",
		prefix="com.sebtools.",
		create=false
	);
	if ( StructKeyExists(Variables,"FileMgr") ) {
		sArgs["FileMgr"] = Variables.FileMgr;
	}

	//Load
	loadService(
		name="FileServer",
		args=sArgs,
		create=true
	);

}

public function runDeferrals() {
	var sDeferral = 0;

	if (
		Attributes["action"] EQ "deferred"
	) {
		
		request["cf_serve"]["hasDeferred"] = true;

		for ( sDeferral in request["cf_serve"]["aDeferrals"] ) {
			serveOutput(
				(sDeferral.Attributes["action"] IS "head"),
				sDeferral.sArgs,
				sDeferral.hashed
			);
		}

		request["cf_serve"]["aDeferrals"] = [];

	}

}

public void function serveOutput(
	required boolean inHead,
	required struct sArgs,
	required string hashed
) {

	if (
		StructKeyExists(Attributes,"nameonly")
		AND
		Attributes["nameonly"] IS true
	) {
		WriteOutput(Variables.FileServer.makeFileURL(ArgumentCollection=Arguments.sArgs));
	} else if ( NOT StructKeyExists(request["cf_serve"],Arguments.hashed) ) {
		
		//Put in head of output in place based on inHead Argument
		if ( Arguments.inHead ) {
			Variables.FileServer.serve(ArgumentCollection=Arguments.sArgs);
		} else {
			WriteOutput(Variables.FileServer.getHTML(ArgumentCollection=Arguments.sArgs));
		}

		request["cf_serve"][Arguments.hashed] = now();
	}

}

private string function convertCSS(required string string) {
	var result = Arguments.string;
	var aUrls = reMatchNoCase("url\((['""])?((?:\\?[^\\()]+)+)\1?\)", result);//Get all URLs from CSS (thanks ChatGPT)
	var aVars = [];
	var str = "";
	var sUrls = {};
	var head = "";
	var hashed = "";

	//Create an array with one entry per unique URL
	for ( str in aUrls ) {
		if ( NOT StructKeyExists(sUrls,str) ) {
			sUrls[str] = true;
			ArrayAppend(
				aVars,
				str
			);
		}
	}

	if (ArrayLen(aVars)  ) {
	//Transform URLs to variable references back to original server
	head &= ":root {";
		for ( str in aVars ) {
			hashed = Hash(str);
			head &= "--#hashed#: url(#getFullURL(getCSSURL(str))#);";
			result = ReplaceNoCase(result, str, "var(--#hashed#)", "ALL");
		}
		head &= "}";
		result = head & Chr(13) & Chr(10) & result
	}

	return result;
}

private string function getCSSURL(required string string) {
 	var aMatches = reMatchNoCase("url\(['""]?(.*?)['""]?\)", Arguments.string);
	var result = Mid(string,5,Len(string)-5);//Strip out "url()"

	if (
		( Left(result,1) EQ "'" AND Right(result,1) EQ "'" )
		OR
		( Left(result,1) EQ '"' AND Right(result,1) EQ '"' )
	) {
		result = Mid(result,2,Len(result)-2);//Strip out surrounding quote marks
	}

	return result;
}

private string function getFullURL(required string url) {
	var result = "";

	//Need to use same protocol as this page is referenced under "//:" won't work because it will match the protocol of the CSS file itself
	if ( CGI.HTTPS EQ "on" ) {
		result = "https://";
	} else {
		result = "http://";
	}

	//Need to refer back to the calling server
	result &= "#CGI.SERVER_NAME#";
	
	//Need to handle relative links
	if ( NOT Left(Arguments["url"],1) EQ "/" ) {
		result &= getDirectoryFromPath(CGI.SCRIPT_NAME);
	}
	
	//Need to include the original URL
	result &= Arguments.url;

	return result;
}

private string function getDefaultFolder() {
	var result = "";
	var taglist = "";
	var tagname = "";

	//If called from another custom tag, use that tag name as the default folder
	if ( StructKeyExists(Variables.Caller,"Caller") ) {
		taglist = GetBaseTagList();
		for ( tagname in ListToArray(taglist) ) {
			if (
				FindNoCase("cf_", tagname)
				AND
				tagname NEQ "cf_serve"
			) {
				result = tagname;
				break;
			}
		}
		result = LCase(ReplaceNoCase(result,"cf_",""));
	}

	return result;
}

/**
* I load the required service
*/
private function loadService(
	required string name,
	string prefix="",
	struct args,
	boolean create=false
) {
	var sArgs = {};

	if ( StructKeyExists(Attributes,Arguments.name) ) {
		Variables[Arguments.name] = Attributes[Arguments.name];
	}

	try {
		cf_service(name=Arguments.name);
	} catch ( Expression e ) {
		if ( NOT e.Message CONTAINS "Cannot find CFML template for custom tag" ) {
			rethrow;
		}
	} catch ( any e) {
		rethrow;
	}
	
	if (
		Arguments.create
		AND
		NOT StructKeyExists(Variables,Arguments.name)
	) {
		if ( StructKeyExists(Arguments,"args") ) {
			sArgs = Arguments.args;
		}
		Variables[Arguments.name] = CreateObject("component","#Arguments.prefix##Arguments.name#").init(ArgumentCollection=sArgs);
	}

}

/**
* I get the contents of a file included from the calling page.
*/
private string function getIncludedFileContents(required string include) {
	var result = savecontent {
		include getIncludedFilePath(Arguments.include);
	}//Get the contents of the file

	return result;
}

private string function getIncludedFilePath(required string include) {
	if ( Left(Arguments.include,1) EQ "/" ) {
		return Arguments.include;
	} else {
		return getIncludedFilePath_Relative(Arguments.include);
	}
}

private string function getIncludedFilePath_Relative(required string include) {
	var ThisPath = GetCurrentTemplatePath();
	var aCallStack = callStackGet();//Get the calling stack (Thanks Adam Cameron!)
	var callingFile = aCallStack.filter(function(item){
		return item.Template NEQ ThisPath;
	})[1]["Template"];//Get first matching template from the stack that isn't the current file.
	var callingDir = getDirectoryFromPath(callingFile);
	var includeRoot = expandPath("/");//Get root path
	var result = callingDir.replace(includeRoot, "/") & Attributes.include;//Get root-relative path

	return result;
}

/**
* I copy the structure with only the specified keys.
*/
private function StructCopyKeys(
	required struct struct,
	required string keys
) {
	var sResult = {};
	var key = "";

	for ( key in ListToArray(Arguments.keys) ) {
		if ( StructKeyExists(Arguments.struct,key) ) {
			sResult[key] = Arguments.struct[key];
		}
	}

	return sResult;
}

/**
* I copy the structure except for the specified keys.
*/
private function StructCopyExceptKeys(
	required struct struct,
	required string keys
) {
	var sResult = {};
	var key = "";

	for ( key in Arguments.struct ) {
		if ( NOT ListFindNoCase(Arguments.keys,key) ) {
			sResult[key] = Arguments.struct[key];
		}
	}

	return sResult;
}

/**
* I determine if the given structure key exists and has a length
*/
private function StructKeyHasLen(struct,key){
	return booleanFormat( StructKeyExists(Arguments.struct,key) AND Len(Trim(Arguments.struct[key])) );
}
</cfscript>
<cfsilent>
<!---
I am a CFQUERYPARAM tag for CF_DMQuery and CF_DMSQL
Version 1.0
Updated: 2017-08-08
Updated: 2010-05-30
--->
<cffunction name="associateParams">
	<cfargument name="basetag" type="string" required="true">
	<cfassociate basetag="#Arguments.basetag#" dataCollection="aParams">
</cffunction>
<cfscript>
if (
	StructKeyExists(Attributes,"name")
	AND
	Len(Attributes["name"])
	AND
	NOT StructKeyExists(Attributes,"value")
	AND
	StructKeyExists(Caller,"Arguments")
	AND
	StructKeyExists(Caller["Arguments"],Attributes["name"])
	AND
	isSimpleValue(Caller["Arguments"][Attributes["name"]])
) {
	Attributes.value = Caller["Arguments"][Attributes["name"]];
}
if (
	StructKeyExists(Attributes,"type")
	AND
	Len(Attributes["type"])
	AND
	NOT StructKeyExists(Attributes,"cfsqltype")
) {
	Attributes.cfsqltype = "CF_SQL_#UCase(Attributes.type)#";
}
param string Attributes.value;
if ( ThisTag.ExecutionMode EQ "Start" ) {
	if ( ListFindNoCase(getBaseTagList(),"CF_DMSQL") ) {
		associateParams("cf_DMSQL");
		ParentData = getBaseTagData("cf_DMSQL");
	} else if ( ListFindNoCase(getBaseTagList(),"CF_DMQuery") ) {
		associateParams("cf_DMQuery");
		ParentData = getBaseTagData("cf_DMQuery");
	} else if ( ListFindNoCase(getBaseTagList(),"cf_DMSQLDisplay") ) {
		associateParams("cf_DMSQLDisplay");
		ParentData = getBaseTagData("cf_DMSQLDisplay");
	}
}
</cfscript>
</cfsilent><cfif ThisTag.ExecutionMode EQ "End" OR NOT ThisTag.HasEndTag><cfoutput>[DataMgrParam:#ArrayLen(ParentData.ThisTag.aParams)#]</cfoutput></cfif>

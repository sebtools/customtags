
<cfif StructKeyExists(Caller,"DataMgr")>
	<cfparam name="attributes.DataMgr" default="#Caller.DataMgr#">
<cfelseif StructKeyExists(Application,"DataMgr")>
	<cfparam name="attributes.DataMgr" default="#Application.DataMgr#">
</cfif>
<cfparam name="attributes.path" default="com.sebtools.DataMgr">
<cfif NOT StructKeyExists(attributes,"DataMgr")>
	<cfinvoke returnvariable="attributes.DataMgr" component="#attributes.path#" method="init" argumentCollection="#attributes#">
	</cfinvoke>
</cfif>
<cfparam name="attributes.DataMgr">
<cfparam name="Attributes.abort" type="boolean" default="false">
<cfif
	ThisTag.HasEndTag
	AND
	ThisTag.ExecutionMode NEQ "End"
>
	<cfexit method="exitTemplate">
</cfif>
<cfscript>
// Get UDFs
if  ( NOT StructKeyExists(Variables,"getDMSQLArray") ) {
	include "DMUdfs.cfm";
}

// user the given SQL if given any
if ( NOT StructKeyExists(Attributes,"sql") ) {
	Attributes.sql = getDMSQLArray();
}

 cr = "
";

Variables.aParams = [];
Variables.sParams = {};

function addParam(required struct sParam) {
	if ( NOT StructKeyExists(sParam,"name") ) {
		sParam.name = "param" & NumberFormat(StructCount(Variables.sParams),"000");
	}
	//Only include the declaration if it hasn't been declared already
	if ( NOT StructKeyExists(Variables.sParams,sParam.name) ) {

		//Get the DB type
		if ( StructKeyExists(sParam,"cfsqltype") ) {
			sParam["dbtype"] = Attributes.DataMgr.getDBDataType(sParam.cfsqltype);
		} else if ( StructKeyExists(sParam,"CF_Datatype") ) {
			sParam["dbtype"] = Attributes.DataMgr.getDBDataType(sParam.CF_Datatype);
		}
		
		if ( sParam["dbtype"] CONTAINS "varchar" ) {
			sParam.value = ReplaceNoCase(sParam.value,"'","''","ALL");
			sParam.value = "'" & sParam.value & "'";
			if ( NOT sParam["dbtype"] CONTAINS ")" ) {
				sParam["dbtype"] &= "(" & Len(sParam.value) & ")";
			}
		}

		if ( sParam["dbtype"] CONTAINS "date" AND Val(Left(sParam.value,1)) ) {
			if ( NOT ListFindNoCase(sParam.value,"'GETDATE()','SYSDATETIME()','CURRENT_TIMESTAMP'") ) {
				sParam.value = "'" & sParam.value & "'";
			}
		}

		ArrayAppend(Variables.aParams,sParam);
		Variables.sParams[sParam.name] = sParam;

	}

	return sParam.name;
}

function getSQLString(required sql,string prev="") {
	var result = "";
	var thistype = "";

	if ( isSimpleValue(Arguments.sql) ) {
		if ( isClause(Arguments.sql) AND prev NEQ "param" ) {

			result = Variables.cr;
		}
		result &= Arguments.sql & " ";
	} else if ( isArray(Arguments.sql) ) {
		for ( var ii=1; ii LTE ArrayLen(Arguments.sql); ii++ ) {
			result &= getSQLString(Arguments.sql[ii]);
			if ( Left(TrIm(result),1) NEQ "@" ) {
				thistype = "param";
			} else {
				thistype = "";
			}
		}
	} else if ( isStruct(Arguments.sql) ) {
		result = "@#addParam(Arguments.sql)# ";
	} else {
		throw("Invalid SQL type: " & GetType(Arguments.sql));
	}

	return result;
}

boolean function isClause(required sql) {
	var aClauses = ["SELECT","FROM","WHERE","GROUP BY","HAVING","ORDER BY"];

	for ( var ii=1; ii LTE ArrayLen(aClauses); ii++ ) {
		if ( Left(Trim(sql),Len(aClauses[ii])) EQ aClauses[ii] ) {
			return true;
		}
	}

	return false;
}

Variables.output = getSQLString(Attributes.sql);


// Handle SQL Parameters
Variables.declarations = "";
for ( sParam in Variables.aParams ) {
	Variables.declarations &= "DECLARE @#sParam.name# AS #sParam.dbtype# = #sParam.value##cr#";
}
Variables.output = Variables.declarations & Variables.output;
</cfscript>
<cfoutput>
<cfif StructKeyExists(Attributes,"label")>
	<h3 style="user-select: none;">#Attributes.label#</h3>
</cfif>
<pre>#Variables.output#
;</pre>
</cfoutput>
<cfif Attributes.abort>
	<cfabort>
<cfelse>
	<hr style="user-select: none;">
</cfif>
<cfsilent>
	<cfparam name="Attributes.name" type="string">
	<cfif ThisTag.ExecutionMode EQ "Start">
		<cfif ListFindNoCase(getBaseTagList(),"CF_DMSQL")>
			<cfset ParentData = getBaseTagData("cf_DMSQL")>
		<cfelseif ListFindNoCase(getBaseTagList(),"CF_DMQuery")>
			<cfset ParentData = getBaseTagData("cf_DMQuery")>
		<cfelseif ListFindNoCase(getBaseTagList(),"cf_DMSQLDisplay")>
			<cfset ParentData = getBaseTagData("cf_DMSQLDisplay")>
		</cfif>
	</cfif>
	<cfset Variables.DataMgr = ParentData.Attributes.DataMgr>

	<!--- Enable output of a simple SQL variable --->
	<cfif REFindNoCase("^@\w[\w\d]*$", Attributes.name)>
		<cfset output = Attributes.name>
	<cfelse>
		<cfset output = Variables.DataMgr.escape(Attributes.name)>
	</cfif>

</cfsilent><cfif ThisTag.ExecutionMode EQ "End" OR NOT ThisTag.HasEndTag><cfoutput>#output#</cfoutput></cfif>

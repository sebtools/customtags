<!---
1.0 RC9 (Build 121)
Last Updated: 2011-10-11
Created by Steve Bryant 2004-06-01
Information: http://www.bryantwebconsulting.com/docs/sebtags/?version=1.0
Documentation:
http://www.bryantwebconsulting.com/docs/sebtags/sebform-basics.cfm?version=1.0
---><cfsilent><cfparam name="request.isSebFormLoaded" type="boolean" default="false">
<cfset TagName = "cf_sebForm"><cfif NOT StructKeyExists(ThisTag,"ExecutionMode")><cfthrow message="#TagName# must be called as a custom tag" type="cftag"></cfif>
<cfif ThisTag.ExecutionMode eq "Start">

	<cfscript>
	Variables.hasFileMgr = false;
	include "sebUdf.cfm";
	</cfscript>

	<cf_serve file="sebForm.js">
	<cfscript>
	/* || TAGINFO INITIALIZATION || */
	TagInfo = StructNew();
	TagInfo.TagName = TagName;
	TagInfo.liErrFields = "";
	fieldlist = "sebformsubmit,pkfield,sebForm_forward,fieldlist";
	TagInfo.arrErrors = ArrayNew(1);
	TagInfo.liQFormAPI = "allowSubmitOnError,autodetect,errorColor,librarypath,resetOnInit,showStatusMsgs,useErrorColorCoding,validateAll";
	TagInfo.liQForm = "_allowSubmitOnError,_locked,_showAlerts";
	TagInfo.liHtmlAtts = "id,class,style,title,autocomplete";
	TagInfo.liRequiredAtts = "";
	TagInfo.sValidations = StructNew();
	TagInfo.sValidations["Email"] = "^['_a-z0-9-]+(\.['_a-z0-9-]+)*@[a-z0-9-]+(\.[a-z0-9-]+)*\.(([a-z]{2,3})|(aero|coop|info|museum|name|jobs|travel))$";
	TagInfo.sValidations["Email"] = "\b\s*[\w\-\+_]+(\.[\w\-\+_]+)*\@[\w\-\+_]+\.[\w\-\+_]+(\.[\w\-\+_]+)*\s*\b";
	TagInfo.sValidations["Email"] = "^[A-Z0-9\._%+-]+@[A-Z0-9.-]+\.[A-Z]+$";
	TagInfo.sValidations["Email"] = "^\w+([\.-]?\w+)*@\w+([\.-]?\w+)*(\.\w{2,3})+$";
	TagInfo.sValidations["Email"] = "\.";
	//TagInfo.sValidations["Email"] = "^[\w\-\+_]+(\.[\w\-\+_]+)*\@[\w\-\+_]+\.[\w\-\+_]+(\.[\w\-\+_]+)*$";
	TagInfo.sValidations["Email"] = "^([a-zA-Z0-9_.-])+@(([a-zA-Z0-9-])+.)+([a-zA-Z0-9]{2,6})+$";
	TagInfo.sValidations["Email"] = "^[^ @]+@[^ @]+$";
	TagInfo.sValidations["GUID"] = "^(\{{0,1}([0-9a-fA-F]){8}-([0-9a-fA-F]){4}-([0-9a-fA-F]){4}-([0-9a-fA-F]){4}-([0-9a-fA-F]){12}\}{0,1})$";
	TagInfo.sValidations["zipcode"] = "^[0-9]{5}(-[0-9]{4})?$";
	TagInfo.sValidations["integer"] = "^[0-9]{0,9}$";
	TagInfo.sValidations["decimal"] = "^[0-9]{0,9}(\.[0-9]*)?$";
	TagInfo.sValidations["url"] = "https?://([-\w\.]+)+(:\d+)?(/([\w/_\.]*(\?\S+)?)?)?";

	Variables.sPhrases = {
		Were_Sorry="We're sorry. Some information is missing or incomplete:",
		please_try_again="Please try again",
		required="required",
		Yes="Yes",
		No="No"
	};

	wysytypes = "xwysiwyg,htmlarea,xstandard";

	/* || ATTRIBUTES INITIALIZATION || */
	if ( NOT StructKeyExists(request,"sebFormNum") ) {
		setDefaultAtt("name","frmSebform");
		request.sebFormNum = 1;
	} else {
		request.sebFormNum = request.sebFormNum + 1;
		setDefaultAtt("name","frmSebform#request.sebFormNum#");
	}
	setDefaultAtt("formname","#attributes.name#");
	setDefaultAtt("id",attributes.formname);
	if ( NOT StructKeyExists(attributes, "config") ) {
		attributes.config = StructNew();
	}
	if ( NOT StructKeyExists(attributes.config, "Fields") ) {
		attributes.config.Fields = StructNew();
	}
	if ( NOT StructKeyExists(attributes.config, "EmailFields") ) {
		attributes.config.EmailFields = StructNew();
	}

	//attributes for this form (by id)
	if ( StructKeyExists(Caller, "sebFormAttributes") ) {
		StructAppend(attributes, Caller.sebFormAttributes, "no");
		if ( StructKeyExists(Caller.sebFormAttributes, "config") ) {
			StructAppend(attributes.config, Caller.sebFormAttributes.config, "no");
		}
	}
	if ( StructKeyExists(request, "cftags") AND StructKeyExists(request.cftags, TagInfo.TagName) AND StructKeyExists(request.cftags[TagInfo.TagName],attributes.id) ) {
		StructAppend(attributes, request.cftags[TagInfo.TagName][attributes.id], "no");
	}
	if ( StructKeyExists(request, "cftags") AND StructKeyExists(request.cftags, TagInfo.TagName) ) {
		StructAppend(attributes, request.cftags[TagInfo.TagName], "no");
	}
	//If it exists, copy the request.cftags.cf_sebForm structure to the attributes structure (do not replace existing attributes variables)
	if ( StructKeyExists(request, "cftags") AND StructKeyExists(request.cftags, "sebtags") ) {
		StructAppend(attributes, request.cftags["sebtags"], "no");
		if ( StructKeyExists(request.cftags["sebtags"], "config") ) {
			StructAppend(attributes.config, request.cftags["sebtags"].config, "no");
			if ( StructKeyExists(request.cftags["sebtags"].config, "Fields") ) {
				StructAppend(attributes.config.Fields, request.cftags["sebtags"].config.Fields, "no");
			}
			if ( StructKeyExists(request.cftags["sebtags"].config, "EmailFields") ) {
				StructAppend(attributes.config.EmailFields, request.cftags["sebtags"].config.EmailFields, "no");
			}
		}
	}
	setDefaultAtt("datasource");
	setDefaultAtt("query");

	setDefaultAtt("method","post");
	//Make form fields work with post or get
	sForm = StructNew();
	sEffectiveHasDataFields = StructNew();
	if ( attributes.method NEQ "post" AND isStruct(url) ) {
		StructAppend(sForm, URL, "no");
	} else {
		StructAppend(sForm, Form, "no");
	}
	StructDelete(sForm,"FieldNames");
	setDefaultAtt("dbtable");
	setDefaultAtt("pkfield");
	setDefaultAtt("pktype","identity"); //identity or GUID
	setDefaultAtt("email");
	setDefaultAtt("emailCC");
	setDefaultAtt("emailBCC");
	if ( Len(attributes.email) AND NOT ( StructKeyExists(attributes,"Mailer") AND isObject(attributes.Mailer) )  ) {
		TagInfo.liRequiredAtts = ListAppend(TagInfo.liRequiredAtts, "mailserver");
	}
	setDefaultAtt("mailserver");
	setDefaultAtt("subject","Form Submission");
	setDefaultAtt("emailfrom",attributes.email);
	setDefaultAtt("sendforward",true);
	/* sendback attribute defaults to sending user to whatever page they came from to get here */
	setDefaultAtt("sendback",false);
	setDefaultAtt("Query_String",CGI.QUERY_STRING);
	setDefaultAtt("stripurlvars","");
	setDefaultAtt("isDeletable","");
	setDefaultAtt("isEditable","");
	setDefaultAtt("minimize","true");
	setDefaultAtt("isSubmitting","false");
	setDefaultAtt("isHandlingFiles",true);
	setDefaultAtt("useqFormAPI",true);
	if ( StructKeyExists(request,"lang") AND Len(Trim(request.lang)) ) {
		setDefaultAtt("lang",request.lang);
	} else {
		setDefaultAtt("lang","");
	}

	Referrer = CGI.HTTP_REFERER;

	if  ( Len(attributes.stripurlvars) ) {
		attributes.Query_String = QueryStringDeleteVar(attributes.stripurlvars,attributes.Query_String);

		if ( ListLen(Referrer,"?") EQ 2 ) {
			Referrer = ListFirst(CGI.HTTP_REFERER,"?") & "?" & QueryStringDeleteVar(attributes.stripurlvars,ListRest(CGI.HTTP_REFERER,"?"));
		}

	}
	setDefaultAtt("Script_Name",CGI.Script_Name);
	setDefaultAtt("Here","#ListLast(Attributes.Script_Name, '/')#?#attributes.Query_String#");
	setDefaultAtt("DefaultForward",Attributes.Here);
	if ( attributes.sendback ) {
		if ( StructKeyExists(sForm,"sebForm_Forward") AND Len(sForm["sebForm_Forward"]) ) {
			setDefaultAtt("forward",sForm["sebForm_Forward"]);
			StructDelete(sForm,"sebForm_Forward");
		} else if ( Len(CGI.HTTP_REFERER) AND ( Right(CGI.HTTP_REFERER,Len(Attributes.Here)) NEQ Attributes.Here ) ) {
			setDefaultAtt("forward",Referrer);
		} else {
			setDefaultAtt("forward",Attributes.DefaultForward);
		}
	}
	setDefaultAtt("forward",Attributes.DefaultForward);

	if ( StructKeyExists(URL,"id") ) {
		setDefaultAtt("recordid",url.id);
	} else {
		setDefaultAtt("recordid",0);
	}
	setDefaultAtt("altertable",false);

	for (i=1; i lte ListLen(TagInfo.liHtmlAtts); i=i+1) {
		thisAtt = ListGetAt(TagInfo.liHtmlAtts, i);
		setDefaultAtt(thisAtt);
	}
	//Add special HTML attributes to form
	ExtraAttributes = "";
	for ( att in Attributes ) {
		if ( ListLen(att,"-") GT 1 ) {
			ExtraAttributes &= ' #LCase(att)#="#Attributes[att]#"';
		}
	}
	if ( attributes.method EQ "post" ) {
		setDefaultAtt("action", "#CGI.SCRIPT_NAME#?#CGI.Query_String#");
	} else {
		setDefaultAtt("action", "#CGI.SCRIPT_NAME#");
	}
	setDefaultAtt("enctype");
	setDefaultAtt("target");
	setDefaultAtt("librarypath","/lib/");
	setDefaultAtt("skinpath","#attributes.librarypath#skins/");
	attributes.formname = ReReplaceNoCase(attributes.formname,"[^a-zA-Z0-9]","","ALL");
	setDefaultAtt("objname","js#attributes.formname#");
	setDefaultAtt("skin","");
	setDefaultAtt("format","");
	setDefaultAtt("emailtype","text");
	setDefaultAtt("replyto","");
	setDefaultAtt("CatchErrTypes","validation");
	setDefaultAtt("debug",false);
	setDefaultAtt("UploadFilePath","");
	setDefaultAtt("UploadBrowserPath","");
	setDefaultAtt("showReqMarkHint",false);
	setDefaultAtt("returnvar","sebForm");
	setDefaultAtt("sebformjs",false);
	setDefaultAtt("EmbedFields",false);
	setDefaultAtt("SubmitBarLabels","#phrase('Submit')#,#phrase('Cancel')#,#phrase('Delete')#");
	setDefaultAtt("deletable",true);
	setDefaultAtt("useSebFieldsOnly",false);
	setDefaultAtt("useSebFormMetaFields",true);
	setDefaultAtt("hasOtherFields",false);
	setDefaultAtt("Config_Label","{[Label][ReqMark][Colon]}");
	setDefaultAtt("useSessionMessages",false);
	setDefaultAtt("Message_Completion","");
	setDefaultAtt("Message_Deletion","");
	setDefaultAtt("yesnodelim","_");

	sInheritedComponent = {};
	// The PageController will inherit a model, but it's possible the model IS the CFC_Component
	if ( attributes.keyExists("CFC_Component") ) {
		if ( StructKeyExists(attributes.CFC_Component, "getInherits") ) {
			sInheritedComponent = attributes.CFC_Component.getInherits();
		} else if ( StructKeyExists(attributes.CFC_Component, "Manager" ) ) {
			sInheritedComponent = attributes.CFC_Component.Manager;
		}
	}
	if ( StructKeyExists(sInheritedComponent, "FileMgr") ) {
		attributes.FileMgr = sInheritedComponent.FileMgr;
	} else if ( StructKeyExists(sInheritedComponent, "Manager") AND StructKeyExists(sInheritedComponent.Manager,"FileMgr") ) {
		attributes.FileMgr = sInheritedComponent.Manager.FileMgr;
	}
	if ( NOT attributes.keyExists("FileMgr") AND Variables.keyExists("FileMgr") ) {
		attributes.FileMgr = Variables.FileMgr;
	}
	if ( attributes.keyExists("FileMgr") ) {
		Variables.hasFileMgr = true;
		setFileMgr(Attributes.FileMgr);
	}

	Caller[attributes.returnvar] = StructNew();
	Caller[attributes.returnvar].fields = StructNew();
	Caller[attributes.returnvar].sForm = sForm;

	ThisTag.output = StructNew();

	doSQLDDL = false;
	</cfscript><!--- || CHECK FOR REQUIRED ATTRIBUTES || ---><cfif Len(TagInfo.liRequiredAtts)><cfloop index="thisReqAtt" list="#TagInfo.liRequiredAtts#"><cfif NOT Len(attributes[thisReqAtt])><cfthrow message="#thisReqAtt# is a required attribute for &lt;#TagInfo.TagName#&gt;" type="cftag"></cfif></cfloop></cfif>
	<cfinclude template="sebtools.cfm">
	<cfscript>
	//Use skins attribute for skins definitions
	if ( StructKeyExists(attributes,"skins") AND isStruct(attributes.skins) ) {
		StructAppend(sebtools.skins,attributes.skins,true);
	}
	attributes.forward = ReplaceNoCase(attributes.forward, '&amp;', '&', 'ALL');
	if ( StructKeyExists(sebtools.skins, attributes.skin) AND NOT Len(attributes.format) ) {
		attributes.format = sebtools.skins[attributes.skin].format;
	}
	if ( NOT Len(attributes.format) ) {
		attributes.format = "semantic";
	}
	// || ADJUST INCOMING ATTRIBUTES ||

	/* Make sure library path ends with "/" */
	if ( right(attributes.librarypath, 1) neq "/" ) {
		attributes.librarypath = attributes.librarypath & "/";
	}
	if ( Len(attributes.class) ) {
		attributes.class = "seb sebform #attributes.class#";
	} else {
		attributes.class = "seb sebform";
	}

	if ( ListLen(attributes.SubmitBarLabels) LT 1 ) {
		attributes.SubmitBarLabels = ListAppend(attributes.SubmitBarLabels,phrase("Submit"));
	}
	if ( ListLen(attributes.SubmitBarLabels) LT 2 ) {
		attributes.SubmitBarLabels = ListAppend(attributes.SubmitBarLabels,phrase("Cancel"));
	}
	if ( ListLen(attributes.SubmitBarLabels) LT 3 ) {
		attributes.SubmitBarLabels = ListAppend(attributes.SubmitBarLabels,phrase("Delete"));
	}

	//Clean up all forms for Mac
	//FixMacPost()
	if (findNoCase("mac", CGI.HTTP_USER_AGENT) AND findNoCase("msie", CGI.HTTP_USER_AGENT)) {
		for (field in sForm) {
			if ((Len(sForm[field]) GTE 2) AND NOT FindNoCase(getTempDirectory(), sForm[field])) {
				sForm[field] = Trim(sForm[field]);
			}
		}
	}

	//Add any specified validations
	if ( StructKeyExists(attributes,"validations") AND isStruct(attributes.validations) ) {
		StructAppend(attributes.validations,TagInfo.sValidations,false);
	} else {
		attributes.validations = TagInfo.sValidations;
	}
	</cfscript>
	<cfif attributes.altertable and (NOT StructKeyExists(attributes,"dbtype") OR NOT Len(attributes.dbtype)) >
		<cfthrow message="You must specify a dbtype (msa,mys,sql) if you set altertable to true." type="cftag">
	</cfif>

	<!--- Get form defaults from component --->
	<cfif
			StructKeyExists(attributes,"CFC_Component")
		AND (
					StructKeyExists(attributes.CFC_Component,"getMetaStruct")
				OR	getMetaData(attributes.CFC_Component).extends.name CONTAINS "_framework.PageController"
				OR	getMetaData(attributes.CFC_Component).extends.name CONTAINS "Master"
				OR	getMetaData(attributes.CFC_Component).extends.name CONTAINS "Records"
			)
	>
		<cftry>
			<cfset sCompMeta = attributes.CFC_Component.getMetaStruct()>
			<cfif StructKeyExists(Variables,"sCompMeta") AND isStruct(sCompMeta)>
				<cfif StructKeyExists(sCompMeta,"arg_pk") AND Len(sCompMeta.arg_pk) AND NOT Len(attributes.pkfield)>
					<cfset attributes.pkfield = sCompMeta.arg_pk>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"method_save") AND Len(sCompMeta.method_save) AND NOT StructKeyExists(attributes,"CFC_Method")>
					<cfset attributes.CFC_Method = sCompMeta.method_save>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"method_get") AND Len(sCompMeta.method_get) AND NOT StructKeyExists(attributes,"CFC_GetMethod")>
					<cfset attributes.CFC_GetMethod = sCompMeta.method_get>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"method_delete") AND Len(sCompMeta.method_delete) AND NOT StructKeyExists(attributes,"CFC_DeleteMethod")>
					<cfset attributes.CFC_DeleteMethod = sCompMeta.method_delete>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"property_deletable") AND Len(sCompMeta.property_deletable)>
					<cfset attributes.isDeletable = sCompMeta.property_deletable>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"property_handles_files") AND isBoolean(sCompMeta.property_handles_files)>
					<cfset attributes.isHandlingFiles = NOT sCompMeta.property_handles_files>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"property_pktype") AND Len(sCompMeta.property_pktype)>
					<cfif attributes.pktype NEQ "identity" AND attributes.pktype NEQ "GUID">
						<cfif attributes.pktype EQ "idstamp">
							<cfset attributes.pktype = "GUID">
						<cfelse>
							<cfset attributes.pktype = "identity">
						</cfif>
					</cfif>
					<cfset attributes.pktype = sCompMeta.property_pktype>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"message_remove") AND Len(sCompMeta.message_remove) AND NOT Len(attributes.Message_Deletion)>
					<cfset attributes.Message_Deletion = sCompMeta.message_remove>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"message_save") AND Len(sCompMeta.message_save) AND NOT Len(attributes.Message_Completion)>
					<cfset attributes.Message_Completion = sCompMeta.message_save>
				</cfif>
				<cfif StructKeyExists(sCompMeta,"catch_types") AND Len(sCompMeta.catch_types) AND NOT ListFindNoCase(attributes.CatchErrTypes,sCompMeta.catch_types)>
					<cfset attributes.CatchErrTypes = ListAppend(attributes.CatchErrTypes,sCompMeta.catch_types)>
				</cfif>
			</cfif>
		<cfcatch>
		</cfcatch>
		</cftry>
	</cfif>

	<!--- Get field defaults from component --->
	<cfif
			StructKeyExists(attributes,"CFC_Component")
		AND (
					StructKeyExists(attributes.CFC_Component,"getFieldsStruct")
				OR	getMetaData(attributes.CFC_Component).extends.name CONTAINS "_framework.PageController"
				OR	getMetaData(attributes.CFC_Component).extends.name CONTAINS "Master"
				OR	getMetaData(attributes.CFC_Component).extends.name CONTAINS "Records"
			)
	>
		<cftry>
			<cfinvoke returnvariable="attributes.sFields" component="#attributes.CFC_Component#" method="getFieldsStruct">
				<cfinvokeargument name="transformer" value="sebField">
				<cfif StructKeyExists(attributes,"pkfield") and Len(attributes.pkfield)>
					<cfinvokeargument name="#attributes.pkfield#" value="#attributes.recordid#">
				</cfif>
			</cfinvoke>
			<!---<cfset attributes.sFields = attributes.CFC_Component.getFieldsStruct(transformer="sebField")>--->
			<!--- If component has getFieldStruct, make sure to catch "Master" errors --->
			<cfif NOT ListFindNoCase(attributes.CatchErrTypes,"Master")>
				<cfset attributes.CatchErrTypes = ListAppend(attributes.CatchErrTypes,"Master")>
			</cfif>
			<cfif NOT ListFindNoCase(attributes.CatchErrTypes,"Records")>
				<cfset attributes.CatchErrTypes = ListAppend(attributes.CatchErrTypes,"Records")>
			</cfif>
		<cfcatch>
		</cfcatch>
		</cftry>
	</cfif>

	<cfscript>
	if ( attributes.pktype eq "GUID" AND Len(attributes.recordid) neq 36 AND NOT (StructKeyExists(attributes,"CFC_Component") AND StructKeyExists(attributes,"CFC_GetMethod")) ) {
		attributes.recordid = '';
	}
	if ( attributes.pktype eq "GUID"  ) {
		datatype = "CF_SQL_IDSTAMP";
	} else {
		datatype = "CF_SQL_INTEGER";
	}
	attributes.datatype = datatype;
	</cfscript>

	<!--- || HTML CONFIGURATION || --->
	<cfset ThisTag.config = StructNew()>
	<cfset ThisTag.config.Fields = StructNew()>
	<cfset ThisTag.config.EmailFields = StructNew()>
	<cfsavecontent variable="ThisTag.config.ErrorHeader"><div class="sebform-error"><cfoutput><b>#phrase("Were_Sorry")#</b><br/><br/><ul>[Errors]</ul><br/>#phrase("please_try_again")#.</div></cfoutput></cfsavecontent>
	<cfsavecontent variable="ThisTag.config.ErrorItem"><li>[Error]</li></cfsavecontent>
	<cfsavecontent variable="ThisTag.config.ReqMark"><span class="sebReq">*</span></cfsavecontent>
	<cfsavecontent variable="ThisTag.config.Colon">:</cfsavecontent>
	<cfif attributes.Format eq "Table">
		<cfsavecontent variable="ThisTag.config.Layout"><cfoutput><div<cfif Len(Trim(attributes.skin))> class=" sebForm-skin-#LCase(attributes.skin)#"</cfif>><div id="sebForm" class="sebFormat-table">[ErrorHeader]<form><table border="0" cellspacing="0" cellpadding="3" class="sebFormTable">[Fields]</table></form></div></div></cfoutput></cfsavecontent>
		<cfsavecontent variable="ThisTag.config.Fields.all"><tr id="row-[id]"><cfoutput><td valign="top" class="label">#attributes.Config_Label#</td><td valign="top">[Input]<div class="sebHelp">[Help]</div><div class="sebValidation"></div></td></tr></cfoutput></cfsavecontent>
	<cfelse>
		<cfsavecontent variable="ThisTag.config.Layout"><cfoutput><div<cfif Len(Trim(attributes.skin))> class=" sebForm-skin-#LCase(attributes.skin)#"</cfif>><div id="sebForm" class="sebFormat-semantic">[ErrorHeader]<form>[Fields]</form></div></div></cfoutput></cfsavecontent>
		<cfsavecontent variable="ThisTag.config.Fields.all"><div id="div-[id]" class="sebfielddiv"><cfoutput>#attributes.Config_Label#[Input]<div class="sebHelp">[Help]</div><div class="sebValidation"></div></div></cfoutput></cfsavecontent>
	</cfif>

	<cfsavecontent variable="ThisTag.config.EmailLayout">[Fields]</cfsavecontent>
	<cfif attributes.emailtype eq "html">
		<cfsavecontent variable="ThisTag.config.EmailFields.all"><cfoutput>{[label][Colon] }[value]<br/>#cr#<br/>#cr#</cfoutput></cfsavecontent>
	<cfelse>
		<cfsavecontent variable="ThisTag.config.EmailFields.all"><cfoutput>{[label][Colon] }[value]#cr##cr#</cfoutput></cfsavecontent>
	</cfif>
	<cfsavecontent variable="ThisTag.config.EmailFields.buttons"></cfsavecontent>

	<cfloop collection="#ThisTag.config#" item="thisConfig">
		<cfif isStruct(ThisTag.config[thisConfig])>
			<cfif NOT StructKeyExists(attributes.config, thisConfig)><cfset attributes.config[thisConfig] = StructNew()></cfif>
			<cfloop collection="#ThisTag.config[thisConfig]#" item="thisSubConfig">
				<cfif
						isStruct(attributes.config[thisConfig])
					AND
						(
								NOT StructKeyExists(attributes.config[thisConfig], thisSubConfig)
							OR	NOT Len(attributes.config[thisConfig][thisSubConfig])
						)
				>
					<cfset attributes.config[thisConfig][thisSubConfig] = ThisTag.config[thisConfig][thisSubConfig]>
				</cfif>
			</cfloop>
		<cfelse>
			<cfif NOT StructKeyExists(attributes.config, thisConfig) OR NOT Len(attributes.config[thisConfig])>
				<cfset attributes.config[thisConfig] = ThisTag.config[thisConfig]>
			</cfif>
		</cfif>
	</cfloop>
	<!--- Email fields key must be a struct --->
	<cfif NOT isStruct(attributes.config["EmailFields"])>
		<cfset temp = attributes.config["EmailFields"]>
		<cfset attributes.config["EmailFields"] = StructNew()>
		<cfset attributes.config["EmailFields"]["all"] = temp>
	</cfif>

	<cftry>
		<cfif Len(attributes.query) AND isQuery(Caller[attributes.query])>
			<cfset attributes.qFormData = Caller[attributes.query]>
		<cfelseif StructKeyExists(attributes,"CFC_Component") AND StructKeyExists(attributes,"CFC_GetMethod") AND Len(Trim(attributes.CFC_GetMethod))>
			<cfset sGetArgs = StructNew()>
			<cfset sGetArgs[attributes.pkfield] = attributes.recordid>
			<cfif StructKeyExists(attributes,"CFC_GetArgs") AND isStruct(attributes.CFC_GetArgs)>
				<cfset StructAppend(sGetArgs,attributes.CFC_GetArgs,"no")>
			</cfif>
			<cfinvoke
				returnvariable="attributes.qFormData"
				component="#attributes.CFC_Component#"
				method="#attributes.CFC_GetMethod#"
				argumentcollection="#sGetArgs#"
			>
			</cfinvoke>
		<cfelseif Len(attributes.datasource) AND Len(attributes.dbtable) AND Len(attributes.pkfield)>
			<cfquery name="attributes.qFormData" datasource="#attributes.datasource#">SELECT * FROM #attributes.dbtable# WHERE #attributes.pkfield# = <cfqueryparam value="#attributes.recordid#" cfsqltype="#datatype#"></cfquery>
		<cfelse>
			<cfset attributes.qFormData = QueryNew('sebform_none')>
		</cfif>
		<cfcatch>
			<cfif isBoolean(attributes.debug) AND attributes.debug>
				<cfrethrow>
			<cfelse>
				<cfset attributes.qFormData = QueryNew('sebform_none')>
				<cfset Caller[attributes.returnvar]["GetError"] = CFCATCH>
			</cfif>
		</cfcatch>
	</cftry>

	<cfif attributes.qFormData.RecordCount AND ListFindNoCase(attributes.qFormData.ColumnList,attributes.pkfield)>
		<cfset attributes.recordid = attributes.qFormData[attributes.pkfield][1]>
	</cfif>
</cfif>


<cfscript>
if ( NOT StructKeyExists(request, "cftags") ) {
	request.cftags = StructNew();
}
if ( NOT StructKeyExists(request.cftags, TagName) ) {
	request.cftags[TagName] = StructNew();
}
if ( NOT StructKeyExists(request.cftags[TagName], "attributes") ) {
	request.cftags[TagName].attributes = StructNew();
}
request.cftags[TagName].attributes = attributes;
Caller[attributes.returnvar].attributes = attributes;
ThisTag.sForm = sForm;

FieldsArrayOutput = "";
</cfscript>

</cfsilent><!--- || CLOSING TAG || ---><cfif ThisTag.ExecutionMode EQ "End">
<!--- Default Fields if possible and none provided --->
<cfif NOT ( StructKeyExists(ThisTag,"qfields") AND ArrayLen(ThisTag.qfields) )>
	<cfset ThisTag.qfields = ArrayNew(1)>
	<cfif ( StructKeyExists(attributes,"FieldsArray") AND isArray(attributes.FieldsArray) ) OR ( StructKeyExists(attributes,"CFC_Component") AND StructKeyExists(attributes.CFC_Component,"getFieldsArray") )>
		<cfif StructKeyExists(attributes,"FieldsArray") AND isArray(attributes.FieldsArray)>
			<cfset aDefFields = attributes.FieldsArray>
		<cfelse>
			<cfinvoke returnvariable="aDefFields" component="#attributes.CFC_Component#" method="getFieldsArray">
				<cfinvokeargument name="transformer" value="sebField">
				<cfif Len(attributes.pkfield)>
					<cfinvokeargument name="#attributes.pkfield#" value="#attributes.recordid#">
				</cfif>
			</cfinvoke>
			<!---<cfset aDefFields = attributes.CFC_Component.getFieldsArray(transformer='sebField')>--->
		</cfif>
		<cfif ArrayLen(aDefFields)>
			<cfsavecontent variable="FieldsArrayOutput">
			<cfloop index="ii" from="1" to="#ArrayLen(aDefFields)#" step="1">
				<cfif isSimpleValue(aDefFields[ii])>
					<cfif StructKeyExists(attributes,"sFields") AND StructKeyExists(attributes.sFields,aDefFields[ii])>
						<cfset aDefFields[ii] = attributes.sFields[aDefFields[ii]]>
					<cfelse>
						<cfset tempname = aDefFields[ii]>
						<cfset aDefFields[ii] = StructNew()>
						<cfset aDefFields[ii]["name"] = tempname>
					</cfif>
				</cfif>
				<!---<cfif StructKeyExists(aDefFields[ii],"type")>--->
					<cfif StructKeyExists(aDefFields[ii],"type") AND aDefFields[ii].type EQ "pkfield">
						<cfset attributes.pkfield = aDefFields[ii].name>
					<cfelse>
						<cfset aDefFields[ii].fieldname = aDefFields[ii].name>
						<cf_sebField fieldname="#aDefFields[ii].name#" defaultAttributes="#aDefFields[ii]#">
					</cfif>
				<!---</cfif>--->
			</cfloop>
			<!---<cfif StructKeyExists(attributes,"CFC_DeleteMethod") AND Len(attributes.CFC_DeleteMethod)>--->
				<cf_sebField type="submit/cancel/delete" id="submitbar">
			<!---<cfelse>
				<cf_sebField type="submit/cancel" id="submitbar">
			</cfif>--->
			</cfsavecontent>
			<cfset ThisTag.GeneratedContent = ThisTag.GeneratedContent & FieldsArrayOutput>
		</cfif>
	</cfif>
</cfif><cfsilent><!--- || CHECK FOR DB TABLE ALTERATION || ---><cfscript>
arrFields = ArrayNew(1);
hasFileField = false;
liRelateTableFields = "";
UniqueFields = "";
MainHasFileField = false;
focusField = "";
SebFieldList = "pkfield";
hasCKEditor = false;
//Check for table alteration
for (thisField=1; thisField lte ArrayLen(ThisTag.qfields); thisField=thisField+1 ) {
	SebFieldList = ListAppend(SebFieldList,ThisTag.qfields[thisField].fieldname);
	SebFieldList = ListAppend(SebFieldList,"delete#ThisTag.qfields[thisField].fieldname#");
	if ( StructKeyExists(ThisTag.qfields[thisField],"otherfield") AND Len(ThisTag.qfields[thisField]["otherfield"]) ) {
		SebFieldList = ListAppend(SebFieldList,ThisTag.qfields[thisField]["otherfield"]);
	}
	/* Add field value to structure returned to page */
	if ( Len(ThisTag.qfields[thisField].fieldname) ) {
		Caller[attributes.returnvar]["fields"][ThisTag.qfields[thisField].fieldname] = ThisTag.qfields[thisField].value;
	}
	/* Add all dbfield except those that are for a related table (used for many-many relations) */
	if ( Len(ThisTag.qfields[thisField].dbfield) AND NOT (StructKeyExists(ThisTag.qfields[thisField],"reltable") AND Len(ThisTag.qfields[thisField].reltable)) ) {
		ArrayAppend(arrFields, ThisTag.qfields[thisField]);

		//If this field is not in the database, mark that a SQL DDL statement is needed
		if ( NOT ListFindNoCase(attributes.qFormData.ColumnList, ThisTag.qfields[thisField].dbfield)  ) {
			doSQLDDL = true;
		}

		//Set enctype correctly for type=file
		if ( ThisTag.qfields[thisField].type eq "file" ) {
			attributes.enctype = "multipart/form-data";
			hasFileField = true;
			MainHasFileField = true;
		}
		if ( StructKeyExists(ThisTag.qfields[thisField],"isunique") AND isBoolean(ThisTag.qfields[thisField].isunique) AND ThisTag.qfields[thisField].isunique ) {
			UniqueFields = ListAppend(UniqueFields,thisField);
		}
	}
	//Check for relatetables
	if ( StructKeyExists(ThisTag.qfields[thisField],"reltable") AND Len(ThisTag.qfields[thisField].reltable) ) {
		liRelateTableFields = ListAppend(liRelateTableFields,thisField);
	}

	if ( ThisTag.qfields[thisField].type neq "hidden" AND NOT Len(focusField) ) {
		focusField = ThisTag.qfields[thisField].fieldname;
	}
	if (ThisTag.qfields[thisField].type == "CKEditor") {
		hasCKEditor = true;
	}
}

// ^^check for subform file fields
if ( StructKeyExists(ThisTag,"subforms") ) {
	//  Loop through subforms
	for ( i=1; i lte ArrayLen(ThisTag.subforms); i=i+1 ) {
		if ( ThisTag.subforms[i].hasFileField ) {
			attributes.enctype = "multipart/form-data";
			hasFileField = true;
		}
	}
	// /Loop through subforms
}
</cfscript>
<!--- || TABLE ALTERATION || --->
<cfif attributes.altertable and doSQLDDL>
	<cfscript>
	Tables = ArrayNew(1);
	ArrayAppend(Tables, StructNew());
	Tables[ArrayLen(Tables)].TableName = attributes.dbtable;
	Tables[ArrayLen(Tables)].Fields = ArrayNew(1);
	Tables[ArrayLen(Tables)].PrimaryKey = attributes.pkfield;
	Tables[ArrayLen(Tables)].Index = "";
		ArrayAppend(Tables[ArrayLen(Tables)].Fields, StructNew());
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].ColumnName = attributes.pkfield;
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].DataType = "int";
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].AllowNulls = False;
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].Length = 4;
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].Increment = True;
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].DefaultValue = "";
	for (thisField=1; thisField lte ArrayLen(arrFields); thisField=thisField+1 ) {
		ArrayAppend(Tables[ArrayLen(Tables)].Fields, StructNew());
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].ColumnName = arrFields[thisField].dbfield;
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].DataType = arrFields[thisField].dbdatatype;
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].AllowNulls = True;
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].Length = arrFields[thisField].length;
		if ( arrFields[thisField].dbfield eq attributes.pkfield ) {
			Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].Increment = True;
		} else {
			Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].Increment = False;
		}
		Tables[ArrayLen(Tables)].Fields[ArrayLen(Tables[ArrayLen(Tables)].Fields)].DefaultValue = "";
	}
	</cfscript>
	<cftry>
		<cf_dbchanges datasource="#attributes.datasource#" dbtype="#attributes.dbtype#" Tables="#Tables#">
		<cfcatch><cfthrow message="&lt;#TagName#&gt;: Error running &lt;cf_dbchanges&gt;. Make sure that the tag is installed in the same directory as &lt;#TagName#&gt;" type="cftag"></cfcatch>
	</cftry>
</cfif>
<cfset Caller[attributes.returnvar]["sebFields"] = ThisTag.qfields>

<cfif Attributes.isSubmitting EQ true AND NOT StructCount(sForm)>
	<cfloop index="ii" from="1" to="#ArrayLen(ThisTag.qFields)#">
		<cfif
				StructKeyExists(ThisTag.qFields[ii],"name")
			AND	StructKeyExists(ThisTag.qFields[ii],"defaultValue")
			AND	Len(ThisTag.qFields[ii].defaultValue)
			AND	ThisTag.qFields[ii].useFieldData IS true
		>
			<cfset sForm[ThisTag.qFields[ii].name] = ThisTag.qFields[ii].defaultValue>
		</cfif>
	</cfloop>
</cfif>

<cfif StructKeyExists(sForm,"sebformsubmit") AND sForm.sebformsubmit EQ Hash(attributes.formname)>
	<cfset Attributes.isSubmitting = true>
</cfif>

<!--- || HANDLE FORM SUBMISSION || --->
<cfif Attributes.isSubmitting EQ true>
	<!--- sebformsubmit only exists to determine form submission, so it is needed after this point --->

	<!--- Scrub other options --->
	<cfloop index="ii" from="1" to="#ArrayLen(ThisTag.qFields)#" step="1">
		<!--- Is this field being passed in? --->
		<cfif StructKeyExists(ThisTag.qFields[ii],"name")>
			<!--- Does it have an "other" option --->
			<cfif
					StructKeyExists(ThisTag.qFields[ii],"hasOtherOption")
				AND	ThisTag.qFields[ii].hasOtherOption IS true
				AND	StructKeyExists(ThisTag.qFields[ii],"otherfield")
				AND	Len(Trim(ThisTag.qFields[ii].otherfield))
				AND	StructKeyExists(sForm,ThisTag.qFields[ii].otherfield)
				AND	Len(Trim(sForm[ThisTag.qFields[ii].otherfield]))
			>
				<cfset isOtherOptionChosen = false>
				<!--- Is an "other" option chosen --->
				<cfif StructKeyExists(sForm,ThisTag.qFields[ii].name) AND Len(Trim(sForm[ThisTag.qFields[ii].name]))>
					<cfif StructKeyExists(ThisTag.qFields[ii],"qSubFields") AND ArrayLen(ThisTag.qFields[ii].qSubFields)>
						<cfloop index="jj" from="1" to="#ArrayLen(ThisTag.qFields[ii].qSubFields)#" step="1">
							<cfif StructKeyExists(ThisTag.qFields[ii].qSubFields[jj],"other") AND ThisTag.qFields[ii].qSubFields[jj].other IS true>
								<cfif ListFindNoCase(sForm[ThisTag.qFields[ii].name],ThisTag.qFields[ii].qSubFields[jj].value)>
									<cfset isOtherOptionChosen = true>
								</cfif>
							</cfif>
						</cfloop>
					</cfif>
				</cfif>

				<cfif NOT isOtherOptionChosen>
					<cfset sForm[ThisTag.qFields[ii].otherfield] = "">
				</cfif>
			</cfif>

			<cfif StructKeyExists(sForm,ThisTag.qFields[ii].name) AND ListFindNoCase(sForm[ThisTag.qFields[ii].name],"SebFormOtherValue")>
				<cfset sForm[ThisTag.qFields[ii].name] = ListDeleteAt(sForm[ThisTag.qFields[ii].name],ListFindNoCase(sForm[ThisTag.qFields[ii].name],"SebFormOtherValue"))>
			</cfif>
		</cfif>
	</cfloop>

	<cfset StructDelete(sForm,"sebformsubmit")>
	<cfscript>
	//useSebFieldsOnly
	if ( attributes.useSebFieldsOnly IS true ) {
		for (field in sForm) {
			if ( NOT ListFindNoCase(SebFieldList,field) ) {
				StructDelete(sForm,field);
			}
		}
	}
	</cfscript>
	<!--- Default pkfield value --->
	<cfif NOT StructKeyExists(sForm,"pkfield")>
		<cfset sForm.pkfield = "">
	</cfif>

	<cfif StructKeyExists(attributes,"filter")>
		<cfif NOT isArray(attributes.filter)>
			<cfset temp = attributes.filter>
			<cfset attributes.filter = ArrayNew(1)>
			<cfset attributes.filter[1] = temp>
		</cfif>
		<cfif isArray(attributes.filter) AND ArrayLen(attributes.filter)>
			<!--- temporarily remove pkfield from form struct --->
			<cfset pkval = sForm.pkfield>
			<cfset StructDelete(sForm,"pkfield")>
			<!--- Process filter(s) --->
			<cfloop index="ii" from="1" to="#ArrayLen(attributes.filter)#" step="1">
				<cfif isObject(attributes.filter[ii]) AND StructKeyExists(attributes.filter[ii],"filter")>
					<cftry>
						<cfset sForm = attributes.filter[ii].filter(sForm)>
					<cfcatch>
						<cfset TagInfo.isValid = false>
						<cfset ArrayAppend(TagInfo.arrErrors, "#CFCATCH.Message#")>
						<cfif StructKeyExists(CFCATCH,"ExtendedInfo") AND Len(CFCATCH.ExtendedInfo)>
							<cfset TagInfo.liErrfields = ListAppend(TagInfo.liErrfields,CFCATCH.ExtendedInfo)>
						</cfif>
						<cfset Caller[attributes.returnvar]["GetError"] = CFCATCH>
					</cfcatch>
					</cftry>
				</cfif>
			</cfloop>
			<!--- put pkfield back into form struct --->
			<cfset sForm.pkfield = pkval>
		</cfif>
	</cfif>

	<cfscript>
	//Check for delete command
	isDeletion = false;
	/* || CHECK FOR DELETION || */
	delFieldName = "sebformDelete";
	/* Following conditional is needed so that a manual delete button can be used. */
	if ( Len(delFieldName) AND StructKeyExists(sForm, delFieldName) AND StructKeyExists(sForm,"pkfield") AND Len(sForm.pkfield) ) {
		isDeletion = true;
	}
	for (thisField=1; thisField lte ArrayLen(ThisTag.qfields); thisField=thisField+1 ) {
		if ( Len(Trim(ThisTag.qfields[thisField].fieldname)) ) {
			//make sure form field exists (mostly for checkboxes and radio buton)
			if (
					ThisTag.qfields[thisField].useFieldData
				AND
					NOT StructKeyExists(sForm, ThisTag.qfields[thisField].fieldname)
			) {
				sForm[ThisTag.qfields[thisField].fieldname] = "";
			}

			if ( isNumeric(ThisTag.qfields[thisField].length) AND ThisTag.qfields[thisField].length gt 0 ) {
				if (
						StructKeyExists(sForm,ThisTag.qfields[thisField].fieldname)
					AND
						Len(sForm[ThisTag.qfields[thisField].fieldname]) gt ThisTag.qfields[thisField].length
				) {
					sForm[ThisTag.qfields[thisField].fieldname] = Left(sForm[ThisTag.qfields[thisField].fieldname],ThisTag.qfields[thisField].length);
				}
			}

			//Check for delete command
			if ( StructKeyExists(sForm, ThisTag.qfields[thisField].fieldname) AND StructKeyExists(sForm,"pkfield") AND Len(sForm.pkfield) ) {
				if ( ThisTag.qfields[thisField].type eq "delete" ) {
					isDeletion = true;
				}
				if ( (ThisTag.qfields[thisField].type eq "submit/cancel/delete") AND StructKeyExists(sForm,ThisTag.qfields[thisField].fieldname) AND (sForm[ThisTag.qfields[thisField].fieldname] eq "Delete") ) {
					isDeletion = true;
				}
			}
			//Set replyto value
			if ( attributes.replyto eq ThisTag.qfields[thisField].fieldname ) {
				attributes.replyto = sForm[ThisTag.qfields[thisField].fieldname];
			}
		}
	}
	//Make sure replyto is a valid email address
	if ( Len(attributes.replyto) AND NOT isEmail(attributes.replyto) ) {
		attributes.replyto = "";
	}
	</cfscript>


	<!--- || HANDLE DELETION || --->
	<!---  If main record is being deleted --->
	<cfif isDeletion>
		<cfif StructKeyExists(attributes,"CFC_Component") AND StructKeyExists(attributes,"CFC_DeleteMethod")>
			<!---<cfset argCollection = StructCopy(sForm)>--->
			<cfset argCollection = StructNew()>
			<cfif Len(Trim(attributes.pkfield))>
				<cfset argCollection[attributes.pkfield] = sForm.pkfield>
			</cfif>
			<cfset StructDelete(argCollection,"pkfield")>
			<cfset StructDelete(argCollection,"sebformDelete")>
			<cfif StructKeyExists(attributes,"CFC_DeleteMethodArgs") AND isStruct(attributes.CFC_DeleteMethodArgs)>
				<cfloop collection="#attributes.CFC_DeleteMethodArgs#" item="key"><cfif Len(Trim(key))>
					<cfset argCollection[key] = attributes.CFC_DeleteMethodArgs[key]>
				</cfif></cfloop>
			</cfif>
			<cfinvoke component="#attributes.CFC_Component#" method="#attributes.CFC_DeleteMethod#" argumentcollection="#argCollection#"></cfinvoke>
		<cfelseif Len(attributes.dbtable)>
			<!---  If main record has a file field --->
			<cfif MainHasFileField>
				<!--- Delete any files when deleting record (unless 'nameconflict' is overwrite - in which case check for any record using that file first) --->
				<!---  Loop through all fields in main table --->
				<cfloop index="thisField" from="1" to="#ArrayLen(arrFields)#" step="1">
					<!---  If this is a file field, delete the file (unless it is still in use) --->
					<cfif arrFields[thisField].type eq "file">
						<cfset thisFile = arrFields[thisField].destination & arrFields[thisField].value>
						<cfif arrFields[thisField].nameconflict eq "overwrite">
							<cfquery name="sebformGetDeleteFiles" datasource="#attributes.datasource#">
							SELECT	#arrFields[thisField].dbfield#
							FROM	#attributes.dbtable#
							WHERE	#attributes.pkfield# <> <cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
								AND	#arrFields[thisField].dbfield# = '#arrFields[thisField].value#'
							</cfquery>
							<cfif sebformGetDeleteFiles.RecordCount EQ 0>
								<cfset deleteFile(FilePath=thisFile, isHandlingFiles=attributes.isHandlingFiles, folder=arrFields[thisField].keyExists("folder")?arrFields[thisField].folder:"", fileName=arrFields[thisField].value)>
							</cfif>
						<cfelse>
							<cfset deleteFile(FilePath=thisFile, isHandlingFiles=attributes.isHandlingFiles, folder=arrFields[thisField].keyExists("folder")?arrFields[thisField].folder:"", fileName=arrFields[thisField].value)>
						</cfif>
					</cfif>
					<!--- /If this is a file field, delete the file (unless it is still in use) --->
				</cfloop>
				<!--- /Loop through all fields in main table --->
			</cfif>
			<!--- /If main record has a file field --->
			<cfquery name="qformDelete" datasource="#attributes.datasource#">
			DELETE
			FROM	#attributes.dbtable#
			WHERE	#attributes.pkfield# = <cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
			</cfquery>
		</cfif>

		<!--- Deletions for subforms: --->
		<!---  If this form has any subforms --->
		<cfif StructKeyExists(ThisTag,"subforms")>
			<!---  Loop over each sub form --->
			<cfloop index="i" from="1" to="#ArrayLen(ThisTag.subforms)#" step="1">
				<!---  If this subform has file fields --->
				<cfif ThisTag.subforms[i].HasFileField>
					<cfquery name="qsubformselectDeleted" datasource="#attributes.datasource#">
					SELECT	*
					FROM	#ThisTag.subforms[i].tablename#
					WHERE	#ThisTag.subforms[i].fkfield# = <cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
					</cfquery>
					<!--- Delete any files that are orphaned by this deletion --->
					<cfoutput query="qsubformselectDeleted">
						<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
							<cfif Len(ThisTag.subforms[i].qfields[thisField].dbfield) AND (ThisTag.subforms[i].qfields[thisField].type eq "file")>
								<cfset thisFile = ThisTag.subforms[i].qfields[thisField].destination & ThisTag.subforms[i].qfields[thisField].value>
								<cfif ThisTag.subforms[i].qfields[thisField].nameconflict eq "overwrite">
									<!--- If nameconflict is overwrite, make sure no other record is using this file --->
									<cfquery name="qsubformdeletedfile" datasource="#attributes.datasource#">
									SELECT	#ThisTag.subforms[i].qfields[thisField].dbfield#
									FROM	#ThisTag.subforms[i].tablename#
									WHERE	#ThisTag.subforms[i].fkfield# <> <cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
										AND	#ThisTag.subforms[i].qfields[thisField].dbfield# = '#ThisTag.subforms[i].qfields[thisField].value#'
									</cfquery>
									<cfif qsubformdeletedfile.RecordCount>
										<cfset deleteFile(FilePath=thisFile, isHandlingFiles=attributes.isHandlingFiles, folder=ThisTag.subforms[i].qfields[thisField].keyExists("folder")?ThisTag.subforms[i].qfields[thisField].folder:"", fileName=ThisTag.subforms[i].qfields[thisField].value)>
									</cfif>
								<cfelse>
									<cfset deleteFile(FilePath=thisFile, isHandlingFiles=attributes.isHandlingFiles, folder=ThisTag.subforms[i].qfields[thisField].keyExists("folder")?ThisTag.subforms[i].qfields[thisField].folder:"", fileName=ThisTag.subforms[i].qfields[thisField].value)>
								</cfif>
							</cfif>
						</cfloop>
					</cfoutput>
					<!--- /Delete any files that are orphaned by this deletion --->
				</cfif>
				<!--- /If this subform has file fields --->
				<cfquery name="qsebformsubDelete" datasource="#attributes.datasource#">
				DELETE
				FROM	#ThisTag.subforms[i].tablename#
				WHERE	#ThisTag.subforms[i].fkfield# = <cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
				</cfquery>
			</cfloop>
			<!---  Loop over each sub form --->
		</cfif>
		<!--- /If this form has any subforms --->
		<cfif attributes.useSessionMessages IS true><cfset setSessionMessage(attributes.Message_Deletion)></cfif>
		<cfif attributes.sendforward><cflocation url="#attributes.forward#" addtoken="no"></cfif>
	</cfif>
	<!--- /If main record is being deleted --->
	<!--- Handle Groups --->
	<cfset sEffectiveHasData = StructNew()>
	<cfif StructKeyExists(ThisTag,"aGroups")>
		<!---  Loop through all groups --->
		<cfloop index="ii" from="1" to="#ArrayLen(ThisTag.aGroups)#" step="1">
			<!--- Perform action when sebGroup has CFC_Method + fkfield and that value isn't being passed in --->
			<cfif
					ThisTag.aGroups[ii].isFKField
				AND	NOT ( StructKeyExists(sForm,ThisTag.aGroups[ii].fkfield) AND Len(Trim(sForm[ThisTag.aGroups[ii].fkfield])) )
			>
				<cfset sGroupData = StructNew()>
				<cfloop index="jj" from="1" to="#ArrayLen(ThisTag.aGroups[ii].aFields)#" step="1">
					<cfif StructKeyExists(ThisTag.aGroups[ii].aFields[jj],"fieldname") AND StructKeyExists(sForm,ThisTag.aGroups[ii].aFields[jj]["fieldname"]) AND Len(Trim(sForm[ThisTag.aGroups[ii].aFields[jj]["fieldname"]]))>
						<cfset sGroupData[ThisTag.aGroups[ii].aFields[jj].dbfield] = sForm[ThisTag.aGroups[ii].aFields[jj].fieldname]>
					</cfif>
				</cfloop>
				<cfif StructKeyExists(ThisTag.aGroups[ii],"CFC_MethodArgs") AND isStruct(ThisTag.aGroups[ii].CFC_MethodArgs)>
					<cfloop collection="#ThisTag.aGroups[ii].CFC_MethodArgs#" item="key"><cfif Len(Trim(key))>
						<cfset sGroupData[key] = ThisTag.aGroups[ii].CFC_MethodArgs[key]>
					</cfif></cfloop>
				</cfif>
				<cfif StructCount(sGroupData)>
					<cfset sEffectiveHasData[ThisTag.aGroups[ii].fkfield] = true>
				</cfif>
				<cfset ThisTag.aGroups[ii].sForm = sGroupData>
				<!--- If any data is passed in for this form, validate required fields --->
				<cfif StructCount(ThisTag.aGroups[ii].sForm)>
					<cfloop index="jj" from="1" to="#ArrayLen(ThisTag.aGroups[ii].aFields)#" step="1">
						<cfif (
										StructKeyExists(ThisTag.aGroups[ii].aFields[jj],"other")
									AND	ThisTag.aGroups[ii].aFields[jj]["other"] IS true
									AND	StructKeyExists(ThisTag.aGroups[ii].aFields[jj],"otherfield")
									AND	Len(ThisTag.aGroups[ii].aFields[jj]["otherfield"])
									AND	StructKeyExists(sForm,ThisTag.aGroups[ii].aFields[jj]["otherfield"])
									AND	Len(Trim(sForm[ThisTag.aGroups[ii].aFields[jj]["otherfield"]]))
						)>
							<cfset sEffectiveHasData[ThisTag.aGroups[ii].fieldname] = true>
						</cfif>
						<cfif
								StructKeyExists(ThisTag.aGroups[ii].aFields[jj],"fieldname")
							AND	StructKeyExists(ThisTag.aGroups[ii].aFields[jj],"isRequiredOnServerForGroup")
							AND	ThisTag.aGroups[ii].aFields[jj].isRequiredOnServerForGroup IS true
							AND	NOT (
										StructKeyExists(sForm,ThisTag.aGroups[ii].aFields[jj]["fieldname"])
									AND	Len(Trim(sForm[ThisTag.aGroups[ii].aFields[jj]["fieldname"]]))
								)
							AND	StructKeyExists(ThisTag.aGroups[ii],"fieldname")
							AND	ThisTag.aGroups[ii].aFields[jj].useFieldData IS true
							AND	NOT StructKeyExists(sEffectiveHasData,ThisTag.aGroups[ii].fieldname)
						>
							<cfscript>
							TagInfo.isValid = false;
							TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, ThisTag.aGroups[ii].aFields[jj].fieldname);
							ArrayAppend(TagInfo.arrErrors, '"#ThisTag.aGroups[ii].aFields[jj].label#" is required.');
							</cfscript>
						</cfif>
					</cfloop>
				</cfif>
			</cfif>
		</cfloop>
		<!--- /Loop through all groups --->
	</cfif>


	<!--- || SERVER-SIDE VALIDATION || --->
	<cfscript>
	if ( NOT StructKeyExists(TagInfo,"isValid") ) {
		TagInfo.isValid = true;
	}


	// %% Add server-side validation for subforms?
	for (thisField=1; thisField lte ArrayLen(arrFields); thisField=thisField+1 ) {
		thisName = arrFields[thisField].fieldname;
		//Add effective has data for "other" fields
		if (
				StructKeyExists(arrFields[thisField],"other")
			AND	arrFields[thisField]["other"] IS true
			AND	StructKeyExists(arrFields[thisField],"otherfield")
			AND	Len(arrFields[thisField]["otherfield"])
			AND	StructKeyExists(sForm,arrFields[thisField]["otherfield"])
			AND	Len(Trim(sForm[arrFields[thisField]["otherfield"]]))
		) {
			sEffectiveHasData[thisName] = true;
		}
		if ( StructKeyExists(sForm, thisName) AND Len(sForm[thisName]) ) {
			if ( arrFields[thisField].type CONTAINS "date" ) {
				sForm[thisName] = Trim(sForm[thisName]);
				if ( isDate(sForm[thisName]) ) {
					sForm[thisName] = DateFormat(sForm[thisName],"mm/dd/yyyy");
				} else {
					TagInfo.isValid = false;
					TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, thisName);
					ArrayAppend(TagInfo.arrErrors, '"#arrFields[thisField].label#" must be a valid date.');
				}
			}
			if ( arrFields[thisField].type IS "time" ) {
				sForm[thisName] = ReReplaceNoCase(sForm[thisName],"\.?m\.?$","m");
				if ( isDate(sForm[thisName]) AND sForm[thisName] LT 1 ) {
					sForm[thisName] = TimeFormat(sForm[thisName],"hh:mm:ss tt");
				} else {
					TagInfo.isValid = false;
					TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, thisName);
					ArrayAppend(TagInfo.arrErrors, '"#arrFields[thisField].label#" must be a valid time.');
				}
			}
			if ( ListFindNoCase("wysiwyg,FCKeditor,HTMLArea",arrFields[thisField].type) AND NOT ( StructKeyExists(arrFields[thisField],"fixAbsoluteLinks") AND arrFields[thisField].fixAbsoluteLinks IS false ) ) {
				sForm[thisName] = fixAbsoluteLinks(sForm[thisName]);
			}
			if ( StructKeyExists(arrFields[thisField],"validationtype") AND arrFields[thisField].validationtype EQ "email" ) {
				sForm[thisName] = REReplaceNoCase(sForm[thisName],"\?|,",".","ALL");
			}
			if ( arrFields[thisField].type EQ "text" AND StructKeyExists(arrFields[thisField],"stripregex") AND Len(arrFields[thisField].stripregex) ) {
				sForm[thisname] = ReReplaceNoCase(sForm[thisname],arrFields[thisField].stripregex,"","ALL");
			}
			if ( arrFields[thisField].type EQ "text" AND StructKeyExists(arrFields[thisField],"regex") AND Len(arrFields[thisField].regex) ) {
				if ( NOT ReFindNoCase(arrFields[thisField].regex,sForm[thisname]) ) {
					TagInfo.isValid = false;
					TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, thisName);
					ArrayAppend(TagInfo.arrErrors, '"#arrFields[thisField].label#" is not valid.');
				}
			}
		} else {
			if (
					arrFields[thisField].isRequiredOnServer
				AND
					arrFields[thisField].useFieldData
				AND
					NOT StructKeyExists(sEffectiveHasData,thisName)
				) {
				TagInfo.isValid = false;
				TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, thisName);
				ArrayAppend(TagInfo.arrErrors, '"#arrFields[thisField].label#" is required.');
			}
		}
		//Make sure not to update a password field if is unchanged (based on Hash)
		/*
		if ( arrFields[thisField].type eq "password" ) {
			if ( Len(arrFields[thisField].dbvalue) AND StructKeyExists(sForm, thisName) AND Trim(sForm[thisName]) eq Left(Hash(arrFields[thisField].dbvalue), Len(arrFields[thisField].dbvalue)) ) {
				sForm[thisName] = arrFields[thisField].dbvalue;
			}
		}
		*/

		/* Run any qform validations */
		if ( Len(arrFields[thisField].qformmethods) ) {
			/* Email Validation */
			if ( ListFindNoCase(arrFields[thisField].qformmethods, "validateEmail()", ";") OR ListFindNoCase(arrFields[thisField].qformmethods, "isEmail()", ";") ) {
				if ( NOT IsEmail(sForm[thisName]) ) {
					TagInfo.isValid = false;
					TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, thisName);
					ArrayAppend(TagInfo.arrErrors, 'Invalid #arrFields[thisField].label# address. Valid addresses are in the format user@domain.com.');
				}
			}
			/* SSN Validation */
			if ( ListFindNoCase(arrFields[thisField].qformmethods, "validateSSN()", ";") OR ListFindNoCase(arrFields[thisField].qformmethods, "isSSN()", ";") ) {
				if ( NOT IsSSN(sForm[thisName]) ) {
					TagInfo.isValid = false;
					TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, thisName);
					ArrayAppend(TagInfo.arrErrors, 'The #arrFields[thisField].label# field must include 9 digits.');
				}
			}
		}
	}
	</cfscript>
	<!--- Check for unique fields --->
	<cfif ListLen(UniqueFields) AND Len(attributes.dbtable)>
		<cfloop index="thisField" list="#UniqueFields#">
			<cfquery name="qCheckUnique" datasource="#attributes.datasource#">
			SELECT	#arrFields[thisField].dbfield#
			FROM	#attributes.dbtable#
			WHERE	#arrFields[thisField].dbfield# =
					<cfif StructKeyExists(sForm, arrFields[thisField].fieldname) AND Len(sForm[arrFields[thisField].fieldname])>
						<cfif Len(arrFields[thisField].datatype)>
							<cfqueryparam value="#sForm[arrFields[thisField].fieldname]#" cfsqltype="#arrFields[thisField].cfdatatype#">
						<cfelseif arrFields[thisField].dbdatatype CONTAINS "date" OR arrFields[thisField].type eq "xdate">
							<cfif attributes.dbtype eq "mys">'#DateFormat(sForm[arrFields[thisField].fieldname],"yyyy-mm-dd")#'<cfelse>#CreateODBCDate(sForm[arrFields[thisField].fieldname])#</cfif>
						<cfelse>
							<cfif isNumeric(sForm[arrFields[thisField].fieldname])>#sForm[arrFields[thisField].fieldname]#<cfelse>'#sForm[arrFields[thisField].fieldname]#'</cfif>
						</cfif>
					<cfelse>
						<cfif arrFields[thisField].isnullable>
							NULL
						<cfelse>
							''
						</cfif>
					</cfif>
			</cfquery>
			<cfscript>
			if ( qCheckUnique.RecordCount ) {
				TagInfo.isValid = false;
				TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, arrFields[thisField].fieldname);
				ArrayAppend(TagInfo.arrErrors, 'The value you entered for <strong>#arrFields[thisField].label#</strong> is already in use and must be unique.');
			}
			</cfscript>
		</cfloop>
	</cfif>
	<!--- /Check for unique fields --->


	<!--- || UPLOADS || --->
	<!---  If any file fields exist in form --->
	<cfif hasFileField>
		<!---  If main table has any file fields --->
		<cfif MainHasFileField>
			<!---  main table uploads --->
			<!---  Loop through all field in maintable --->
			<cfloop index="thisField" from="1" to="#ArrayLen(arrFields)#" step="1">
				<cfset thisName = arrFields[thisField].fieldname>
				<!---  If this is a file field --->
				<cfif Len(thisName) AND arrFields[thisField].type eq "file">
					<cfset thisFile = arrFields[thisField].destination & arrFields[thisField].value>
					<!--- Attempt upload --->
					<!---  If form contains uploaded file or file is manually deleted --->
					<cfscript>
					formContainsUpload = (
							StructKeyExists(sForm,"#thisName#")
						AND	Len(sForm[thisName])
						AND	sForm[thisName] neq "."
						AND	FindNoCase(getTempDirectory(), sForm[thisName])
					);
					fileIsManualDelete = (
							StructKeyExists(sForm,"delete#thisName#")
						AND	Val(sForm["delete#thisName#"])
					);
					if ((formContainsUpload OR fileIsManualDelete)) {
						// Delete old file before upload
						if (arrFields[thisField].nameconflict eq "overwrite" OR fileIsManualDelete) {
							doFileDelete = true;
							// Handle old school sebForm functionality
							if ( Len(Trim(attributes.dbtable)) AND Len(attributes.datasource) ) {
								doFileDelete = false;
								deleteFileSQL = "
									SELECT	#arrFields[thisField].dbfield#
									FROM	#attributes.dbtable#
									WHERE	#arrFields[thisField].dbfield# = '#arrFields[thisField].value#'
										AND	#attributes.pkfield# <> :formPKField
								";
								qsebformGetDeleteFile = QueryExecute(
									deleteFileSQL,
									{formPKField: {value: sForm.pkfield, cfsqltype: datatype}},
									{datasource: attributes.datasource}
								);

								if ( NOT qsebformGetDeleteFile.RecordCount ) {
									doFileDelete = true;
								}
							}
							if ( doFileDelete ) {
								// Setting isHandlingFiles=true because a Records component will not handle this for us.
								deleteFile(FilePath=thisFile, isHandlingFiles=true, folder=arrFields[thisField].keyExists("folder")?arrFields[thisField].folder:"", fileName=arrFields[thisField].value);
							}
						}
					}
					</cfscript>
					<!---  If form contains uploaded file --->
					<cfif formContainsUpload>
						<cftry>
							<!--- Correct accept for MS Word --->
							<cfif ListFindNoCase(arrFields[thisField].accept,"application/msword") AND NOT ListFindNoCase(arrFields[thisField].accept,"application/unknown")>
								<cfset arrFields[thisField].accept = ListAppend(arrFields[thisField].accept,"application/unknown")>
							</cfif>
							<cfif ListFindNoCase(arrFields[thisField].accept,"application/msword") AND NOT ListFindNoCase(arrFields[thisField].accept,"application/octet-stream")>
								<cfset arrFields[thisField].accept = ListAppend(arrFields[thisField].accept,"application/octet-stream")>
							</cfif>
							<!--- Correct accept for MS Excel --->
							<cfif ListFindNoCase(arrFields[thisField].accept,"application/vnd.ms-excel") AND NOT ListFindNoCase(arrFields[thisField].accept,"application/octet-stream")>
								<cfset arrFields[thisField].accept = ListAppend(arrFields[thisField].accept,"application/octet-stream")>
							</cfif>
							<cftry>
								<cfinvoke returnvariable="sFile" method="uploadFile">
									<cfinvokeargument name="FileField" value="#thisName#">
									<cfinvokeargument name="Destination" value="#Trim(arrFields[thisField].destination)#">
									<cfinvokeargument name="NameConflict" value="#arrFields[thisField].nameconflict#">
									<cfif Len(arrFields[thisField].accept)>
										<cfinvokeargument name="Accept" value="#arrFields[thisField].accept#">
									</cfif>
									<cfinvokeargument name="extensions" value="#arrFields[thisField].extensions#">
									<cfinvokeargument name="Mode" value="#arrFields[thisField].mode#">
									<cfinvokeargument name="isHandlingFiles" value="#attributes.isHandlingFiles#">
									<cfinvokeargument name="folder" value="#arrFields[thisField].keyExists('folder')?arrFields[thisField].folder:''#">
								</cfinvoke>
							<cfcatch>
								<!--- If failed file was rejected because it is same file as being used for this record, try again with overwrite --->
								<cfif
										(
												StructKeyExists(attributes,"qFormData")
											AND	isQuery(attributes.qFormData)
										)
									AND	(
												Len(attributes.pkfield)
											AND	ListFindNoCase(attributes.qFormData.ColumnList,attributes.pkfield)
											AND	StructKeyExists(sForm,attributes.pkfield)
											AND	attributes.qFormData[attributes.pkfield][1] EQ sForm[attributes.pkfield]
										)
									AND	ListFindNoCase(attributes.qFormData.ColumnList,arrFields[thisField].dbfield)
									AND	CFCATCH.Message CONTAINS "File overwriting is not permitted"
									AND	CFCATCH.Detail CONTAINS attributes.qFormData[arrFields[thisField].dbfield][1]
								>
									<cfinvoke returnvariable="sFile" method="uploadFile">
										<cfinvokeargument name="FileField" value="#thisName#">
										<cfinvokeargument name="Destination" value="#Trim(arrFields[thisField].destination)#">
										<cfinvokeargument name="NameConflict" value="overwrite">
										<cfif Len(arrFields[thisField].accept)>
											<cfinvokeargument name="Accept" value="#arrFields[thisField].accept#">
										</cfif>
										<cfinvokeargument name="extensions" value="#arrFields[thisField].extensions#">
										<cfinvokeargument name="Mode" value="#arrFields[thisField].mode#">
										<cfinvokeargument name="isHandlingFiles" value="#attributes.isHandlingFiles#">
										<cfinvokeargument name="folder" value="#arrFields[thisField].keyExists('folder')?arrFields[thisField].folder:''#">
									</cfinvoke>
								<cfelse>
									<cfrethrow>
								</cfif>
							</cfcatch>
							</cftry>
							<!--- Only mess with the file for field if sebForm is handling files. --->
							<cfif attributes.isHandlingFiles>
								<!--- Set form field (unless it has an unaccepted extension) --->
								<cfif Len(sFile.ServerFile) AND NOT ( Len(Trim(arrFields[thisField].extensions)) AND NOT ListFindNoCase(Trim(arrFields[thisField].extensions),ListLast(sFile.ServerFile,".")) )>
									<cfset sForm[thisName] = fixFileName(sFile.ServerFile,Trim(arrFields[thisField].destination))>
								<cfelse>
									<cfset StructDelete(sForm,thisName)>
								</cfif>
							</cfif>
						<cfcatch>
							<cfscript>
							//sForm[thisName] = arrFields[thisField].value;
							StructDelete(sForm,thisName);
							TagInfo.isValid = false;
							TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, thisName);
							ArrayAppend(TagInfo.arrErrors, '#arrFields[thisField].label#: #CFCATCH.Message#: #CFCATCH.Detail#');
							</cfscript>
						</cfcatch>
						</cftry>
					<cfelse>
						<cfif StructKeyExists(sForm,"delete#thisName#") AND sForm["delete#thisName#"] IS true>
							<cfset sForm[thisName] = "">
						<cfelse>
							<cfset sForm[thisName] = arrFields[thisField].value>
							<cfset StructDelete(sForm,thisName)>
						</cfif>
					</cfif>
					<!--- /If form contains uploaded file --->
				</cfif>
				<!--- /If this is a file field --->
			</cfloop>
			<!--- /Loop through all field in maintable --->
			<!--- /main table uploads --->
		</cfif>
		<!--- /If main table has any file fields --->
		<!---  subform uploads  --->
		<cfif StructKeyExists(ThisTag,"subforms")>
			<!---  Loop through subforms --->
			<cfloop index="i" from="1" to="#ArrayLen(ThisTag.subforms)#" step="1">
				<!---  If this subform has any file fields --->
				<cfif ThisTag.subforms[i].HasFileField>
					<!---  If this record has existing entries for this subform --->
					<cfif ThisTag.subforms[i].qsubdata_RecordCount>
						<!---  Loop through all records in subform --->
						<cfloop index="j" from="1" to="#ThisTag.subforms[i].qsubdata_RecordCount#" step="1">
							<cfset RecordID = ThisTag.subforms[i].qsubdata[ThisTag.subforms[i].pkfield][j]>
							<cfset prefix = "#ThisTag.subforms[i].prefix#e#RecordID#_">
							<!---  Loop through fields --->
							<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
								<!---  Only handle file fields --->
								<cfif Len(ThisTag.subforms[i].qfields[thisField].fieldname) AND ThisTag.subforms[i].qfields[thisField].type eq "file">
									<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
									<!--- If file is uploaded for this field or file is manually delete --->
									<cfif ( Len(sForm[FormFieldName]) AND sForm[FormFieldName] neq "." AND FindNoCase(getTempDirectory(), sForm[FormFieldName]) ) OR (StructKeyExists(sForm,"delete#FormFieldName#") AND sForm["delete#FormFieldName#"])>
										<cfif Len(sForm[FormFieldName]) AND sForm[FormFieldName] neq "." AND FindNoCase(getTempDirectory(), sForm[FormFieldName])>
											<cfset thisFile = ThisTag.subforms[i].qfields[thisField].destination & sForm[FormFieldName]>
										<cfelse>
											<cfset thisFile = ThisTag.subforms[i].qfields[thisField].destination & ThisTag.subforms[i].qsubdata[ThisTag.subforms[i].qfields[thisField].dbfield][j]>
										</cfif>

										<!--- Delete unused file if it is being removed or updated --->
										<cfif ThisTag.subforms[i].qfields[thisField].nameconflict eq "overwrite">
											<cfquery name="qsebformGetDeleteFile" datasource="#attributes.datasource#">
											SELECT	#ThisTag.subforms[i].qfields[thisField].dbfield#
											FROM	#ThisTag.subforms[i].tablename#
											WHERE	#ThisTag.subforms[i].pkfield# <> <cfqueryparam value="#RecordID#" cfsqltype="#datatype#">
												AND	#ThisTag.subforms[i].qfields[thisField].dbfield# = '#ThisTag.subforms[i].qfields[thisField].value#'
											</cfquery>
											<cfif qsebformGetDeleteFile.RecordCount eq 0>
												<cfset deleteFile(FilePath=thisFile, isHandlingFiles=attributes.isHandlingFiles, folder=ThisTag.subforms[i].qfields[thisField].keyExists("folder")?ThisTag.subforms[i].qfields[thisField].folder:"", fileName=ThisTag.subforms[i].qfields[thisField].value)>
											</cfif>
										<cfelse>
											<cfset deleteFile(FilePath=thisFile, isHandlingFiles=attributes.isHandlingFiles, folder=ThisTag.subforms[i].qfields[thisField].keyExists("folder")?ThisTag.subforms[i].qfields[thisField].folder:"", fileName=ThisTag.subforms[i].qfields[thisField].value)>
										</cfif>
									</cfif>
									<!--- If file is uploaded for this field --->
									<cfif Len(sForm[FormFieldName]) AND sForm[FormFieldName] neq "." AND FindNoCase(getTempDirectory(), sForm[FormFieldName])>
										<cftry>
											<cfif ListFindNoCase(ThisTag.subforms[i].qfields[thisField].accept,"application/msword") AND NOT ListFindNoCase(ThisTag.subforms[i].qfields[thisField].accept,"application/unknown")>
												<cfset arrFields[thisField].accept = ListAppend(arrFields[thisField].accept,"application/unknown")>
											</cfif>
											<cfset sFile = uploadFile(filefield="#FormFieldName#",destination="#ThisTag.subforms[i].qfields[thisField].destination#",nameconflict="#ThisTag.subforms[i].qfields[thisField].nameconflict#",accept="#ThisTag.subforms[i].qfields[thisField].accept#",extensions="#ThisTag.subforms[i].qfields[thisField].extensions#",mode="#ThisTag.subforms[i].qfields[thisField].mode#",isHandlingFiles=attributes.isHandlingFiles, folder=ThisTag.subforms[i].qfields[thisField].keyExists("folder")?ThisTag.subforms[i].qfields[thisField].folder:"")>
											<!--- Only mess with the file for field if sebForm is handling files. --->
											<cfif attributes.isHandlingFiles>
												<cfset sForm[FormFieldName] = fixFileName(sFile.ServerFile,Trim(ThisTag.subforms[i].qfields[thisField].destination))>
											</cfif>
										<cfcatch>
											<cfscript>
											sForm[thisName] = "";
											TagInfo.isValid = false;
											TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, FormFieldName);
											ArrayAppend(TagInfo.arrErrors, '#ThisTag.subforms[i].qfields[thisField].label#: #CFCATCH.Message#: #CFCATCH.Detail#');
											</cfscript>
										</cfcatch>
										</cftry>
									<cfelse>
										<!--- If no form field is passed, set it to the value in the database (if one exists) --->
										<cfscript>
										if ( StructKeyExists(sForm,"delete#FormFieldName#") AND sForm["delete#FormFieldName#"] ) {
											sForm[FormFieldName] = "";
										} else {
											if ( Len(ThisTag.subforms[i].qfields[thisField].dbfield) AND ListFindNoCase(ThisTag.subforms[i].qsubdata_ColumnList, ThisTag.subforms[i].qfields[thisField].dbfield) ) {
												sForm[FormFieldName] = ThisTag.subforms[i].qsubdata[ThisTag.subforms[i].qfields[thisField].dbfield][j];
											}
										}
										</cfscript>
									</cfif>
								</cfif>
								<!--- /Only handle file fields --->
							</cfloop>
							<!---  Loop through fields --->
						</cfloop>
						<!--- /Loop through all records in subform --->
					</cfif>
					<!--- /If this record has existing entries for this subform --->
					<!---  If records can be added to this subform --->
					<cfif ThisTag.subforms[i].addrows gt 0>
						<!---  Loop through all potential new rows --->
						<cfloop index="j" from="1" to="#ThisTag.subforms[i].addrows#" step="1">
							<cfset prefix = "#ThisTag.subforms[i].prefix#a#j#_">
							<!---  Loop through fields --->
							<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
								<!---  Only handle file fields --->
								<cfif Len(ThisTag.subforms[i].qfields[thisField].fieldname) AND ThisTag.subforms[i].qfields[thisField].type eq "file">
									<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
									<!--- If file is uploaded for this field --->
									<cfif Len(sForm[FormFieldName]) AND sForm[FormFieldName] neq "." AND FindNoCase(getTempDirectory(), sForm[FormFieldName])>
										<cfset thisFile = ThisTag.subforms[i].qfields[thisField].destination & sForm[FormFieldName]>
										<cfif ListFindNoCase(ThisTag.subforms[i].qfields[thisField].accept,"application/msword") AND NOT ListFindNoCase(ThisTag.subforms[i].qfields[thisField].accept,"application/unknown")>
											<cfset arrFields[thisField].accept = ListAppend(arrFields[thisField].accept,"application/unknown")>
										</cfif>
										<cftry>
											<cfset sFile = uploadFile(filefield="#FormFieldName#",destination="#ThisTag.subforms[i].qfields[thisField].destination#",nameconflict="#ThisTag.subforms[i].qfields[thisField].nameconflict#",accept="#ThisTag.subforms[i].qfields[thisField].accept#",extensions="#ThisTag.subforms[i].qfields[thisField].extensions#",mode="#ThisTag.subforms[i].qfields[thisField].mode#",isHandlingFiles=attributes.isHandlingFiles, folder=ThisTag.subforms[i].qfields[thisField].keyExists("folder")?ThisTag.subforms[i].qfields[thisField].folder:"")>
											<!--- Only mess with the file for field if sebForm is handling files. --->
											<cfif attributes.isHandlingFiles>
												<cfset sForm[FormFieldName] = fixFileName(sFile.ServerFile,Trim(ThisTag.subforms[i].qfields[thisField].destination))>
											</cfif>
										<cfcatch>
											<cfscript>
											sForm[thisName] = "";
											TagInfo.isValid = false;
											TagInfo.liErrFields = ListAppend(TagInfo.liErrFields, FormFieldName);
											ArrayAppend(TagInfo.arrErrors, '#ThisTag.subforms[i].qfields[thisField].label#: #CFCATCH.Message#: #CFCATCH.Detail#');
											</cfscript>
										</cfcatch>
										</cftry>
									<cfelse><!--- If no form field is being uploaded, set the value of the form to empty --->
										<cfset sForm[FormFieldName] = "">
									</cfif>
								</cfif>
								<!--- /Only handle file fields --->
							</cfloop>
							<!---  Loop through fields --->
						</cfloop>
						<!--- /Loop through all potential new rows --->
					</cfif>
					<!--- /If records can be added to this subform --->
				</cfif>
				<!--- /If this subform has any file fields --->
			</cfloop>
			<!--- /Loop through subforms --->
		</cfif>
		<!--- /subform uploads  --->
	</cfif>
	<!---  If any file fields exist in form --->



	<!--- || HANDLE INSERT/UPDATE || --->
	<cftry>
		<!---  If validation passes, add/edit data --->
		<cfif TagInfo.isValid>
			<cfif
					StructKeyExists(Attributes,"CFC_Component")
				AND	StructKeyExists(Attributes,"CFC_Method")
				AND	Len(Attributes.CFC_Method)
				AND	isObject(Attributes.CFC_Component)
			>
				<cfset argCollection = Duplicate(sForm)>
				<!--- Handle Groups --->
				<cfif StructKeyExists(ThisTag,"aGroups")>
					<!---  Loop through all groups --->
					<cfloop index="ii" from="1" to="#ArrayLen(ThisTag.aGroups)#" step="1">
						<!--- Perform action when sebGroup has CFC_Method + fkfield and that value isn't being passed in --->
						<cfif StructKeyExists(ThisTag.aGroups[ii],"sForm") AND StructCount(ThisTag.aGroups[ii].sForm)>
							<!--- Need to recopy data to struct for any data massaging done by main sebForm tag --->
							<cfloop collection="#ThisTag.aGroups[ii].sForm#" item="key">
								<cfif StructKeyExists(sForm,key)>
									<cfset ThisTag.aGroups[ii].sForm[key] = sForm[key]>
								</cfif>
							</cfloop>
							<cfinvoke
								returnvariable="Variables.CFC_Result"
								component="#ThisTag.aGroups[ii].CFC_Component#"
								method="#ThisTag.aGroups[ii].CFC_Method#"
								argumentcollection="#ThisTag.aGroups[ii].sForm#"
							>
							</cfinvoke>
							<cfif StructKeyExists(Variables,"CFC_Result")>
								<cfset argCollection[ThisTag.aGroups[ii].fkfield] = CFC_Result>
							</cfif>
						</cfif>
					</cfloop>
					<!--- /Loop through all groups --->
				</cfif>
				<!--- Handle subforms --->
				<cfif TagInfo.isValid AND StructKeyExists(ThisTag,"subforms")>
					<!---  Loop through all subforms --->
					<cfloop index="i" from="1" to="#ArrayLen(ThisTag.subforms)#" step="1">
						<cfset aSubFormData = ArrayNew(1)>
						<!---  If subform has records --->
						<cfif ThisTag.subforms[i].qsubdata_RecordCount>
							<!---  Loop through all existing records in subform --->
							<cfloop index="j" from="1" to="#ThisTag.subforms[i].qsubdata_RecordCount#" step="1">
								<cfset CurrRecordID = ThisTag.subforms[i].qsubdata[ThisTag.subforms[i].pkfield][j]>
								<cfset prefix = "#ThisTag.subforms[i].prefix#e#CurrRecordID#_">

								<cfset ArrayAppend(aSubFormData,StructNew())>

								<cfset isDeletion = true>

								<cfset aSubFormData[Arraylen(aSubFormData)][ThisTag.subforms[i].pkfield] = CurrRecordID>
								<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
									<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
									<cfset aSubFormData[Arraylen(aSubFormData)][ThisTag.subforms[i].qfields[thisField].dbfield] = sForm[FormFieldName]>
									<cfif Len(Trim(sForm[FormFieldName]))>
										<cfset isDeletion = false>
									</cfif>
									<cfset StructDelete(argCollection,FormFieldName)>
									<cfset StructDelete(argCollection,"#FormFieldName#_countdown")>
									<cfset StructDelete(argCollection,"#FormFieldName#_countup")>
								</cfloop>
								<cfif isDeletion AND StructKeyExists(ThisTag.subforms[i],"CFC_DeleteMethod")>
									<!--- <cfdump var="#aSubFormData[Arraylen(aSubFormData)]#"><cfabort> --->
									<cfif StructKeyExists(ThisTag.subforms[i],"CFC_Component") AND isObject(ThisTag.subforms[i]["CFC_Component"])>
										<cfinvoke component="#ThisTag.subforms[i].CFC_Component#" method="#ThisTag.subforms[i].CFC_DeleteMethod#" argumentcollection="#aSubFormData[ArrayLen(aSubFormData)]#"></cfinvoke>
									<cfelse>
										<cfinvoke component="#attributes.CFC_Component#" method="#ThisTag.subforms[i].CFC_DeleteMethod#" argumentcollection="#aSubFormData[ArrayLen(aSubFormData)]#"></cfinvoke>
									</cfif>
									<cfset ArrayDeleteAt(aSubFormData,Arraylen(aSubFormData))>
								</cfif>
							</cfloop>
						</cfif>

						<!--- If subform can add records --->
						<cfif ThisTag.subforms[i].addrows>
							<!---  Loop over all possible new entries for subforms --->
							<cfloop index="j" from="1" to="#ThisTag.subforms[i].addrows#" step="1">
								<cfset prefix = "#ThisTag.subforms[i].prefix#a#j#_">
								<!--- /Check for populated fields (new record) --->
								<cfset isNewRecord = false>
								<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
									<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
									<cfif StructKeyExists(sForm,FormFieldName) AND Len(sForm[FormFieldName]) AND (sForm[FormFieldName] neq ThisTag.subforms[i].qfields[thisField].defaultvalue)>
										<cfset isNewRecord = true>
									</cfif>
								</cfloop>
								<!--- /Check for populated fields (new record) --->
								<!---  If this is a new record --->
								<cfif isNewRecord>
									<cfset ArrayAppend(aSubFormData,StructNew())>
									<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
										<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
										<cfset aSubFormData[Arraylen(aSubFormData)][ThisTag.subforms[i].qfields[thisField].dbfield] = sForm[FormFieldName]>
										<cfset StructDelete(argCollection,FormFieldName)>
										<cfset StructDelete(argCollection,"#FormFieldName#_countdown")>
										<cfset StructDelete(argCollection,"#FormFieldName#_countup")>
									</cfloop>
								<cfelse>
									<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
										<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
										<cfset StructDelete(argCollection,FormFieldName)>
										<cfset StructDelete(argCollection,"#FormFieldName#_countdown")>
										<cfset StructDelete(argCollection,"#FormFieldName#_countup")>
									</cfloop>
								</cfif>
								<!--- /If this is a new record --->
							</cfloop>
							<!--- /Loop over all possible new entries for subform --->
						</cfif>
						<!--- /Insert new records into subform --->
						<cfif StructKeyExists(ThisTag.subforms[i],"fieldname")>
							<cfset argCollection[ThisTag.subforms[i].fieldname] = Duplicate(aSubFormData)>
						<cfelse>
							<cfset ThisTag.subforms[i].aSubFormData = Duplicate(aSubFormData)>
						</cfif>
					</cfloop>
				</cfif>
				<!--- <cfloop collection="#sForm#" item="field">
					<cfif Len(Trim(sForm[field]))>
						<cfset argCollection[field] = sForm[field]>
					</cfif>
				</cfloop> --->
				<cfif TagInfo.isValid>
					<cfif StructKeyExists(attributes,"CFC_MethodArgs") AND isStruct(attributes.CFC_MethodArgs)>
						<cfloop collection="#attributes.CFC_MethodArgs#" item="key"><cfif Len(Trim(key))>
							<cfset argCollection[key] = attributes.CFC_MethodArgs[key]>
						</cfif></cfloop>
					</cfif>
					<cfif StructKeyExists(sForm,"pkfield") AND Len(Trim(sForm.pkfield))>
						<cfset argCollection[attributes.pkfield] = sForm.pkfield>
					</cfif>
					<cfset StructDelete(argCollection,"pkfield")>
					<cfset StructDelete(argCollection,"sebformDelete")>
					<!--- Perform CFC Method --->
					<cfinvoke component="#attributes.CFC_Component#" method="#attributes.CFC_Method#" argumentcollection="#argCollection#" returnvariable="CFC_Result"></cfinvoke>
					<!--- Perform CFC Methods for sub forms --->
					<cfif StructKeyExists(ThisTag,"subforms")>
						<cfloop index="i" from="1" to="#ArrayLen(ThisTag.subforms)#" step="1">
							<cfif StructKeyExists(ThisTag.subforms[i],"CFC_Method") AND Len(ThisTag.subforms[i].CFC_Method) AND StructKeyExists(ThisTag.subforms[i],"aSubFormData") AND ArrayLen(ThisTag.subforms[i].aSubFormData)>
								<cfloop index="j" from="1" to="#ArrayLen(ThisTag.subforms[i].aSubFormData)#" step="1">
									<cfset argCollection = Duplicate(ThisTag.subforms[i].aSubFormData[j])>
									<cfif StructKeyExists(ThisTag.subforms[i],"fkfield")>
										<cfif StructKeyExists(Variables,"CFC_Result")>
											<cfset argCollection[ThisTag.subforms[i].fkfield] = CFC_Result>
										<cfelseif StructKeyExists(sForm,"pkfield") AND Len(sForm.pkfield)>
											<cfset argCollection[ThisTag.subforms[i].fkfield] = sForm.pkfield>
										</cfif>
									</cfif>
									<cfif StructKeyExists(ThisTag.subforms[i],"CFC_Component") AND isObject(ThisTag.subforms[i]["CFC_Component"])>
										<cfinvoke component="#ThisTag.subforms[i].CFC_Component#" method="#ThisTag.subforms[i].CFC_Method#" argumentcollection="#argCollection#"></cfinvoke>
									<cfelse>
										<cfinvoke component="#attributes.CFC_Component#" method="#ThisTag.subforms[i].CFC_Method#" argumentcollection="#argCollection#"></cfinvoke>
									</cfif>
								</cfloop>
							</cfif>
						</cfloop>
					</cfif>
					<!--- So that result from CFC can be passed to next page. %%Need to add to docs --->
					<cfif StructKeyExists(Variables,"CFC_Result") AND isSimpleValue(CFC_Result) AND Len(CFC_Result) AND attributes.forward CONTAINS "{result}">
						<cfset attributes.forward = ReplaceNoCase(attributes.forward, "{result}", CFC_Result, "ALL")>
						<cfset attributes.Message_Completion = ReplaceNoCase(attributes.Message_Completion, "{result}", CFC_Result, "ALL")>
					</cfif>
					<!--- Ability to return variable to page. %%Need to add to docs --->
					<cfif StructKeyExists(Variables,"CFC_Result") AND StructKeyExists(Attributes,"CFC_ReturnVar") AND isSimpleValue(Attributes.CFC_ReturnVar) AND Len(Trim(Attributes.CFC_ReturnVar))>
						<cfset Caller[Attributes.CFC_ReturnVar] = CFC_Result>
					</cfif>
				</cfif>
			<cfelse>
				<!--- If datasource has a value, then update the database --->
				<cfif Len(attributes.datasource) AND Len(attributes.dbtable)>
					<!---  Main table updates/inserts --->
					<cfif Len(sForm.pkfield)>
						<!--- Edit data --->
						<cfquery name="qsebformUpdate" datasource="#attributes.datasource#">
						UPDATE	#attributes.dbtable#
						SET		<cfset fieldcount = 0>
						<cfloop index="thisField" from="1" to="#ArrayLen(arrFields)#" step="1"><cfif NOT Len(arrFields[thisField].reltable)>
							<cfif NOT arrFields[thisField].locked>
								<cfset fieldcount = fieldcount + 1>
								<cfif fieldcount gt 1>,</cfif>
								<cfset thisName = arrFields[thisField].fieldname>
								#arrFields[thisField].dbfield# =
								<cfif StructKeyExists(sForm, arrFields[thisField].fieldname) AND Len(sForm[arrFields[thisField].fieldname])>
									<cfif Len(arrFields[thisField].cfdatatype)>
										<cfqueryparam value="#sForm[arrFields[thisField].fieldname]#" cfsqltype="#arrFields[thisField].cfdatatype#">
									<cfelseif arrFields[thisField].dbdatatype CONTAINS "date" OR arrFields[thisField].type eq "xdate">
										<cfif StructKeyExists(attributes,"dbtype") AND attributes.dbtype eq "mys">'#DateFormat(sForm[arrFields[thisField].fieldname],"yyyy-mm-dd")#'<cfelse>#CreateODBCDate(sForm[arrFields[thisField].fieldname])#</cfif>
									<cfelse>
										<cfif isNumeric(sForm[arrFields[thisField].fieldname])>#sForm[arrFields[thisField].fieldname]#<cfelse>'#sForm[arrFields[thisField].fieldname]#'</cfif>
									</cfif>
								<cfelse>
									<cfif arrFields[thisField].isnullable>
										NULL
									<cfelse>
										''
									</cfif>
								</cfif>
								<!--- <cfif thisField lt ArrayLen(arrFields)>,</cfif> --->
							</cfif>
						</cfif></cfloop>
						WHERE	#attributes.pkfield# = <cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
						</cfquery>
					<cfelse>
						<!--- Add data --->
						<!--- Use identity/autonumber or generate next key --->
						<cfquery name="qsebformInsert" datasource="#attributes.datasource#">
						INSERT INTO #attributes.dbtable#(
						<cfloop index="thisField" from="1" to="#ArrayLen(arrFields)#" step="1"><cfset thisName = arrFields[thisField].fieldname>
							#arrFields[thisField].dbfield#<cfif thisField lt ArrayLen(arrFields)>,</cfif>
						</cfloop>
						)
						VALUES(
						<cfloop index="thisField" from="1" to="#ArrayLen(arrFields)#" step="1"><cfset thisName = arrFields[thisField].fieldname><cfparam name="sForm.#thisName#" default="">
							<cfif Len(sForm[arrFields[thisField].fieldname])>
								<cfif Len(arrFields[thisField].cfdatatype)>
									<cfqueryparam value="#sForm[arrFields[thisField].fieldname]#" cfsqltype="#arrFields[thisField].cfdatatype#">
								<cfelseif arrFields[thisField].dbdatatype CONTAINS "date" OR arrFields[thisField].type eq "xdate">
									<cfif attributes.dbtype eq "mys">'#DateFormat(sForm[arrFields[thisField].fieldname],"yyyy-mm-dd")#'<cfelse>#CreateODBCDate(sForm[arrFields[thisField].fieldname])#</cfif>
								<cfelse>
									<cfif isNumeric(sForm[arrFields[thisField].fieldname])>#sForm[arrFields[thisField].fieldname]#<cfelse>'#sForm[arrFields[thisField].fieldname]#'</cfif>
								</cfif>
							<cfelse>
								<cfif arrFields[thisField].isnullable>
									NULL
								<cfelse>
									''
								</cfif>
							</cfif>
							<cfif thisField lt ArrayLen(arrFields)>,</cfif>
						</cfloop>
						)
						</cfquery>
						<cfquery name="qGetPKfield" datasource="#attributes.datasource#" maxrows="1">
						SELECT		#attributes.pkfield#
						FROM		#attributes.dbtable#
						ORDER BY	#attributes.pkfield# DESC
						</cfquery>
						<cfset sForm.pkfield = qGetPKfield[attributes.pkfield][1]>
					</cfif>
					<!--- /Main table updates/inserts --->
					<!--- Relate table inserts/updates --->
					<!--- <cfoutput>|#liRelateTableFields#|</cfoutput><cfabort> --->
					<cfif Len(liRelateTableFields)>
						<cfloop index="thisField" list="#liRelateTableFields#">
							<cfif StructKeyExists(ThisTag.qfields[thisField],"reltable") AND Len(ThisTag.qfields[thisField].reltable)>
								<cfquery name="qRelateData" datasource="#attributes.datasource#">
								SELECT	#attributes.pkfield# AS pkfield, #ThisTag.qfields[thisField].subvalues# AS fkfield
								FROM	#ThisTag.qfields[thisField].reltable#
								WHERE	#attributes.pkfield# = <cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
								</cfquery>
								<cfset liCurrValues = ValueList(qRelateData.fkfield)>
								<!--- Run Deletes --->
								<cfparam name="sForm.#ThisTag.qfields[thisField].fieldname#" default="">
								<cfloop index="thisFkVal" list="#liCurrValues#">
									<cfif NOT ListFindNoCase(sForm[ThisTag.qfields[thisField].fieldname], thisFkVal)>
										<cfquery name="qDeleteRelate" datasource="#attributes.datasource#">
										DELETE
										FROM	#ThisTag.qfields[thisField].reltable#
										WHERE	#attributes.pkfield# = <cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
											AND	#ThisTag.qfields[thisField].subvalues# = <cfqueryparam value="#thisFkVal#" cfsqltype="#ThisTag.qfields[thisField].fkdatatype#">
										</cfquery>
									</cfif>
								</cfloop>
								<!--- /Run Deletes --->
								<!--- Run Inserts --->
								<cfloop index="formFkVal" list="#sForm[ThisTag.qfields[thisField].fieldname]#">
									<cfif Len(formFkVal) AND NOT ListFindNoCase(liCurrValues, formFkVal)>
										<cfquery name="qAddRelate" datasource="#attributes.datasource#">
										INSERT INTO	#ThisTag.qfields[thisField].reltable# (
											#attributes.pkfield#,
											#ThisTag.qfields[thisField].subvalues#
										)
										VALUES (
											<cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">,
											<cfqueryparam value="#formFkVal#" cfsqltype="#ThisTag.qfields[thisField].fkdatatype#">
										)
										</cfquery>
									</cfif>
								</cfloop>
								<!--- /Run Inserts --->
							</cfif>
						</cfloop>
					</cfif>
					<!--- /Relate table inserts/updates --->
					<!---  sub table inserts/updates --->
					<cfif StructKeyExists(ThisTag,"subforms")>
						<!---  Loop through all subforms --->
						<cfloop index="i" from="1" to="#ArrayLen(ThisTag.subforms)#" step="1">
							<!---  If subform has records --->
							<cfif ThisTag.subforms[i].qsubdata_RecordCount>
								<!---  Loop through all existing records in subform --->
								<cfloop index="j" from="1" to="#ThisTag.subforms[i].qsubdata_RecordCount#" step="1">
									<cfset CurrRecordID = ThisTag.subforms[i].qsubdata[ThisTag.subforms[i].pkfield][j]>
									<cfset prefix = "#ThisTag.subforms[i].prefix#e#CurrRecordID#_">
									<!---  Edit subform --->
									<cfquery name="qsebformUpdate" datasource="#attributes.datasource#">
									UPDATE	#ThisTag.subforms[i].tablename#
									SET
									<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
										<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
										<cfif Len(ThisTag.subforms[i].qfields[thisField].dbfield) AND StructKeyExists(sForm,"#FormFieldName#") AND NOT ThisTag.subforms[i].qfields[thisField].locked>
											#ThisTag.subforms[i].qfields[thisField].dbfield# =
											<cfif Len(sForm[FormFieldName])>
												<cfif Len(ThisTag.subforms[i].qfields[thisField].cfdatatype)>
													<cfqueryparam value="#sForm[FormFieldName]#" cfsqltype="#ThisTag.subforms[i].qfields[thisField].cfdatatype#">
												<cfelseif ThisTag.subforms[i].qfields[thisField].dbdatatype CONTAINS "date" OR ThisTag.subforms[i].qfields[thisField].type eq "xdate">
													<cfif attributes.dbtype eq "mys">'#DateFormat(sForm[FormFieldName],"yyyy-mm-dd")#'<cfelse>#CreateODBCDate(sForm[FormFieldName])#</cfif>
												<cfelse>
													<cfif isNumeric(sForm[FormFieldName])>#sForm[FormFieldName]#<cfelse>'#sForm[FormFieldName]#'</cfif>
												</cfif>
											<cfelse>
												<cfif ThisTag.subforms[i].qfields[thisField].isnullable>
													NULL
												<cfelse>
													''
												</cfif>
											</cfif>
											,
										</cfif>
									</cfloop><!--- Need to be able to handle any data type for pkfield --->
									#ThisTag.subforms[i].fkfield# = #sForm.pkfield#
									WHERE	#ThisTag.subforms[i].pkfield# = <cfqueryparam value="#CurrRecordID#" cfsqltype="#ThisTag.subforms[i].datatype#">
									</cfquery>
									<!--- /Edit subform --->
								</cfloop>
								<!--- /Loop through all existing records in subform --->
							</cfif>
							<!--- /If subform has records --->
							<!---  Insert new records into subform --->
							<cfif ThisTag.subforms[i].addrows>
								<!---  Loop over all possible new entries for subforms --->
								<cfloop index="j" from="1" to="#ThisTag.subforms[i].addrows#" step="1">
									<cfset prefix = "#ThisTag.subforms[i].prefix#a#j#_">
									<!--- /Check for populated fields (new record) --->
									<cfset isNewRecord = false>
									<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
										<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
										<cfif StructKeyExists(sForm,"#FormFieldName#") AND Len(sForm[FormFieldName]) AND (sForm[FormFieldName] neq ThisTag.subforms[i].qfields[thisField].defaultvalue)>
											<cfset isNewRecord = true>
										</cfif>
									</cfloop>
									<!--- /Check for populated fields (new record) --->
									<!---  If this is a new record --->
									<cfif isNewRecord>
										<cfquery name="qsebformInsert" datasource="#attributes.datasource#">
										INSERT INTO #ThisTag.subforms[i].tablename#(
										<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
										<cfif Len(ThisTag.subforms[i].qfields[thisField].dbfield)>
											<cfset thisName = ThisTag.subforms[i].qfields[thisField].fieldname>
											#ThisTag.subforms[i].qfields[thisField].dbfield#,
										</cfif>
										</cfloop>
											#ThisTag.subforms[i].fkfield#
										)
										VALUES(
										<cfloop index="thisField" from="1" to="#ArrayLen(ThisTag.subforms[i].qfields)#" step="1">
										<cfif Len(ThisTag.subforms[i].qfields[thisField].dbfield)>
											<cfset FormFieldName = "#prefix##ThisTag.subforms[i].qfields[thisField].fieldname#">
											<cfif Len(sForm[FormFieldName])>
												<cfif Len(ThisTag.subforms[i].qfields[thisField].cfdatatype)>
													<cfqueryparam value="#sForm[FormFieldName]#" cfsqltype="#ThisTag.subforms[i].qfields[thisField].cfdatatype#">
												<cfelseif ThisTag.subforms[i].qfields[thisField].dbdatatype CONTAINS "date" OR ThisTag.subforms[i].qfields[thisField].type eq "xdate">
													<cfif attributes.dbtype eq "mys">#DateFormat(sForm[FormFieldName],"yyyy-mm-dd")#<cfelse>#CreateODBCDate(sForm[FormFieldName])#</cfif>
												<cfelse>
													<cfif isNumeric(sForm[FormFieldName])>#sForm[FormFieldName]#<cfelse>'#sForm[FormFieldName]#'</cfif>
												</cfif>
											<cfelse>
												<cfif ThisTag.subforms[i].qfields[thisField].isnullable>
													NULL
												<cfelse>
													''
												</cfif>
											</cfif>
											,
										</cfif>
										</cfloop>
											<cfqueryparam value="#sForm.pkfield#" cfsqltype="#datatype#">
										)
										</cfquery>
									</cfif>
									<!--- /If this is a new record --->
								</cfloop>
								<!--- /Loop over all possible new entries for subform --->
							</cfif>
							<!--- /Insert new records into subform --->
						</cfloop>
						<!--- /Loop through all subforms --->
					</cfif>
					<!--- /sub table inserts/updates --->
				</cfif>
				<!--- <cfset ThisTag.GeneratedContent = ""> --->
			</cfif>
			<!--- || SEND EMAIL || --->
			<cfif Len(attributes.email)><!--- %%Email needs to include subform stuff as well --->
				<!--- If attributes.email has value, send an email --->
				<cfset Attachments = "">
				<cfset EmailFieldsOutput = "">
				<cfloop index="thisField" from="1" to="#ArrayLen(arrFields)#" step="1"><cfset thisName = arrFields[thisField].fieldname>
					<cfscript>
					if ( arrFields[thisField].type eq "file" AND StructKeyExists(sForm,thisName) AND Len(sForm[thisName]) ) {
						Attachments = ListAppend(Attachments, "#arrFields[thisField].destination##sForm[thisName]#");
					} else {
						if ( StructKeyExists(attributes.config["EmailFields"], arrFields[thisField].type) ) {
							ThisFieldOutput = attributes.config["EmailFields"][arrFields[thisField].type];
						} else if ( ListFindNoCase(request.liButtonTypes, arrFields[thisField].type) AND StructKeyExists(attributes.config["EmailFields"], "buttons") ) {
							ThisFieldOutput = attributes.config["EmailFields"]["buttons"];
						} else {
							ThisFieldOutput = attributes.config["EmailFields"].all;
						}
						if ( Len(Trim(arrFields[thisField].label)) ) {
							ThisFieldOutput = ReplaceNoCase(ThisFieldOutput,  "{", "", "ALL");
							ThisFieldOutput = ReplaceNoCase(ThisFieldOutput,  "}", "", "ALL");
						} else {
							ThisFieldOutput = REReplaceNoCase(ThisFieldOutput,"{[^}]*}","","ALL");
						}
						ThisFieldOutput = ReplaceNoCase(ThisFieldOutput, "[id]", arrFields[thisField].id);
						ThisFieldOutput = ReplaceNoCase(ThisFieldOutput, "[Label]", arrFields[thisField].label);
						ThisFieldOutput = ReplaceNoCase(ThisFieldOutput, "[value]", arrFields[thisField].display);
						ThisFieldOutput = ReplaceNoCase(ThisFieldOutput, "[Input]", "");
						ThisFieldOutput = ReplaceNoCase(ThisFieldOutput, "[ReqMark]", "");
						if ( Len(Trim(arrFields[thisField].label)) ) {
							ThisFieldOutput = ReplaceNoCase(ThisFieldOutput, "[Colon]", ":", "ALL");
						} else {
							ThisFieldOutput = ReplaceNoCase(ThisFieldOutput, "[Colon]", "", "ALL");
						}
						EmailFieldsOutput = EmailFieldsOutput & ThisFieldOutput;
					}
					</cfscript>
				</cfloop>
				<cfscript>
				ThisTag.output.EmailLayout = ReplaceNoCase(attributes.config.EmailLayout,  "[Fields]", EmailFieldsOutput);
				ThisTag.GeneratedContent = "";
				</cfscript>
				<cfif StructKeyExists(attributes,"Mailer") AND isObject(attributes.Mailer) AND StructKeyExists(attributes.Mailer,"send")>
					<cfinvoke
						component="#attributes.Mailer#"
						method="send"
					>
						<cfinvokeargument name="To" value="#attributes.email#">
						<cfinvokeargument name="CC" value="#attributes.emailCC#">
						<cfinvokeargument name="BCC" value="#attributes.emailBCC#">
						<cfinvokeargument name="ReplyTo" value="#attributes.replyto#">
						<cfinvokeargument name="From" value="#attributes.emailfrom#">
						<cfinvokeargument name="Subject" value="#attributes.subject#">
						<cfinvokeargument name="type" value="#attributes.emailtype#">
						<cfinvokeargument name="Contents" value="#ThisTag.output.EmailLayout#">
						<cfif Len(Attachments)>
							<cfinvokeargument name="Attachments" value="#Attachments#">
						</cfif>
					</cfinvoke>
				<cfelseif Len(attributes.mailserver)>
					<cfmail to="#attributes.email#" cc="#attributes.emailCC#" bcc="#attributes.emailBCC#" replyto="#attributes.replyto#" from="#attributes.emailfrom#" subject="#attributes.subject#" server="#attributes.mailserver#" type="#attributes.emailtype#">#ThisTag.output.EmailLayout#<cfloop index="thisAttach" list="#Attachments#"><cfmailparam file="#thisAttach#"></cfloop></cfmail>
				</cfif>
			</cfif>
			<cfif attributes.useSessionMessages IS true><cfset setSessionMessage(attributes.Message_Completion)></cfif>
			<cfif attributes.sendforward><cflocation url="#attributes.forward#" addtoken="no"></cfif>
		</cfif>
		<!--- /If validation passes, add/edit data --->
		<cfcatch type="Any">
			<cfscript>
			sError = StructCopy(CFCATCH);
			while ( StructKeyExists(sError,"RootCause") ) {
				sError = sError["RootCause"];
			}
			Caller[attributes.returnvar]["GetError"] = sError;

			if ( Len(attributes.CatchErrTypes) AND ListFindNoCase(attributes.CatchErrTypes,sError.type) ) {
				Caller[attributes.returnvar].CaughtError = sError;
				Variables.isErrorArray = false;
				//If error comes back as a JSON array, merge that into the error array. Otherwise, add the message to the error array.
				if ( isJSON(sError.Message) ) {
					Variables.aErrorMessages = DeserializeJSON(sError.Message);
					Variables.isErrorArray = isArray(Variables.aErrorMessages);
				}
				if ( Variables.isErrorArray ) {
					ArrayAppend(TagInfo.arrErrors,Variables.aErrorMessages,true);
				} else {
					if ( StructKeyExists(sError,"Detail") AND Len(Trim(sError.Detail)) ) {
						ArrayAppend(TagInfo.arrErrors, "#sError.Message#: #sError.Detail#");
					} else {
						ArrayAppend(TagInfo.arrErrors, "#sError.Message#");
					}
				}
				if ( StructKeyExists(sError,"ExtendedInfo") AND Len(Trim(sError.ExtendedInfo)) ) {
					TagInfo.liErrfields = ListAppend(TagInfo.liErrfields,sError.ExtendedInfo);
				}
			} else {
				rethrow;
			}
			</cfscript>
		</cfcatch>
	</cftry>
</cfif>

<!--- || GENERATE OUTPUT || --->
<cfscript>
if ( Len(TagInfo.liErrFields) OR ArrayLen(TagInfo.arrErrors) ) {
	cfgErrorItems = "";
	for ( thisErr in TagInfo.arrErrors ) {
		cfgErrorItems &= ReplaceNoCase(Attributes.config.ErrorItem, "[Error]", thisErr);
	}
	ThisTag.output.ErrorHeader = ReplaceNoCase(attributes.config.ErrorHeader, "[Errors]", cfgErrorItems);
} else {
	ThisTag.output.ErrorHeader = "";
}

aJSAtts = [];
JSAttJS = "";
MyHead = "";
if ( NOT request.isSebFormLoaded ) {
	// Serve a JS file for any "on" event attributes
	liServeJSAtts = "onFocus,onBlur,onChange,onClick,onDblClick,onMouseDown,onMouseUp,onMouseOver,onMouseMove,onMouseOut,onKeyPress,onKeyDown,onKeyUp";
	aNameFields = ["radio","checkbox","yesno"];
	ThisTag.qFields.each(function(field) {
		liServeJSAtts.listEach(function(att) {
			sJSAtt = {};
			if (field.keyExists(att)) {
				if (aNameFields.containsNoCase(field.type) and att eq "onChange") {
					sJSAtt['selector'] = 'input[name="#field.fieldname#"]';
				} else {
					sJSAtt['selector'] = '###field.id#';
				}
				sJSAtt['type'] = field.type;
				sJSAtt['id'] = field.id;
				sJSAtt['fieldname'] = field.fieldname;
				sJSAtt['att'] = LCase(att.right(att.len() - 2));
				sJSAtt['action'] = field[att];
				aJSAtts.append(sJSAtt);
			}
		});
	});
	if (aJSAtts.len()) {
		cfsavecontent(variable='JSAttJS') {
			writeOutput("window.addEventListener('DOMContentLoaded', () => { ");
			aJSAtts.each(function(jsAtt) {
				// Need a valid variable name
				if (jsAtt.selector contains 'input[name=' and (jsAtt.att neq 'change' or (jsAtt.att eq 'change' and aNameFields.containsNoCase(jsAtt.type)))) {
					writeOutput("
						let e#jsAtt.fieldname# = document.querySelectorAll('#jsAtt.selector#');
						if (NodeList.prototype.isPrototypeOf(e#jsAtt.fieldname#)) {
							e#jsAtt.fieldname#.forEach(el => {
								el.addEventListener('#jsAtt.att#', (event) => {#jsAtt.action#});
							});
						}
					");
				} else {
					writeOutput("
						let e#jsAtt.fieldname# = document.querySelector('#jsAtt.selector#');
						if (Element.prototype.isPrototypeOf(e#jsAtt.fieldname#)) {
							e#jsAtt.fieldname#.addEventListener('#jsAtt.att#', (event) => {#jsAtt.action#});
						}
					");
				}
			});
			writeOutput(" });");
		}
	}

	if ( hasCKEditor ) {
		MyHead &= '<script type="text/javascript" src="https://cdn.ckeditor.com/4.5.9/full/ckeditor.js"></script>';
	}
	if ( Attributes.useqFormAPI ) {
		MyHead &= '<script src="#attributes.librarypath#qforms.js" type="text/javascript"></script>';
	}
	if ( Len(attributes.skin) ) {
		MyHead &= '<link rel="stylesheet" type="text/css" href="#attributes.skinpath##attributes.skin#.css">';
	}
	if ( Attributes.sebformjs IS true ) {
		//MyHead &= '<script type="text/javascript" src="#attributes.librarypath#sebform.js"></script>';
	}
	MyScript = "";
		if ( attributes.sebformjs IS true ) {
			MyScript &= "oSebForm = new sebForm(librarypath='#attributes.librarypath#');";
			if ( StructKeyExists(ThisTag,"aFKGroups") ) {
				for ( sFKGroup in ThisTag.aFKGroups ) {
					MyScript &= 'oSebForm.setFKGroup("#sFKGroup.fkfield#","#sFKGroup.id#","#sFKGroup.fields#");';
				}
			}
		} else if ( Attributes.useqFormAPI ) {
			MyScript &= 'qFormAPI.setLibraryPath("#attributes.librarypath#");';
			MyScript &= 'qFormAPI.include("*");';
		}
		if ( Attributes.useqFormAPI ) {
			for ( thisAPIvar in ListToArray(TagInfo.liQFormAPI) ) {
				if ( StructKeyExists(attributes, thisAPIvar) ) {
					MyScript &= "qFormAPI.#thisAPIvar# = ";
					if ( isBoolean(attributes[thisAPIvar]) OR isNumeric(attributes[thisAPIvar]) ) {
						MyScript &= "#attributes[thisAPIvar]#;";
					} else {
						MyScript &= "'#attributes[thisAPIvar]#';";
					}
				}
			}
		}
	if ( Len(MyScript) ) {
		MyHead &= '<script language="JavaScript" type="text/javascript">#MyScript#</script>';
	}
	// Generate any qform API property
	request.isSebFormLoaded = true;
}
if ( Len(Trim(MyHead)) ) {
	cfhtmlhead( text=MyHead );
}
</cfscript>

<cfoutput>

<cfif Len(Trim(JSAttJS))>
	<cf_serve type="js">#JSAttJS#</cf_serve>
</cfif>

<cfsavecontent variable="ThisTag.output.form">
<form name="#attributes.formname#"<cfloop index="thisHtmlAtt" list="#TagInfo.liHtmlAtts#"><cfif Len(attributes[thisHtmlAtt])> #thisHtmlAtt#="#attributes[thisHtmlAtt]#"</cfif></cfloop><cfif Len(attributes.action)> action="#xmlFormat(attributes.action)#"</cfif><cfif Len(attributes.method)> method="#attributes.method#"</cfif><cfif Len(attributes.enctype)> enctype="#attributes.enctype#"</cfif><cfif Len(attributes.target)> target="#attributes.target#"</cfif>#ExtraAttributes#><cfif attributes.sendback AND attributes.sendforward>
<input type="hidden" name="sebForm_forward" value="#HTMLEditFormat(Referrer)#"/>
</cfif><cfif attributes.useSebFormMetaFields><input type="hidden" name="sebformsubmit" value="#Hash(attributes.formname)#"/></cfif><cfif attributes.method EQ "get"><cfloop list="#attributes.Query_String#" delimiters="&" index="urlvalpair"><cfif ListLen(urlvalpair,"=") EQ 2 AND NOT ListFindNoCase(fieldlist,ListFirst(urlvalpair,"="))>
<input type="hidden" name="#HTMLEditFormat(ListFirst(urlvalpair,"="))#" value="#HTMLEditFormat(ListLast(urlvalpair,"="))#"/></cfif></cfloop></cfif>
<cfif attributes.useSebFormMetaFields><cfif ListFindNoCase(attributes.qFormData.ColumnList, attributes.pkfield)><input type="hidden" name="pkfield" value="#HTMLEditFormat(attributes.qFormData[attributes.pkfield][1])#"/><cfelse><input type="hidden" name="pkfield" value=""/></cfif></cfif><cfloop index="thisField" from="1" to="#ArrayLen(arrFields)#" step="1"><cfif arrFields[thisField].type EQ "hidden">
<input type="hidden" name="#arrFields[thisField].fieldname#"<cfif Len(arrFields[thisField].id)> id="#arrFields[thisField].id#"</cfif> value="#HTMLEditFormat(arrFields[thisField].value)#"/></cfif></cfloop><cfif attributes.EmbedFields IS true><cfloop collection="#sForm#" item="ffname"><cfif NOT ListFindNoCase(SebFieldList,ffname)>
<input type="hidden" name="#LCase(HTMLEditFormat(ffname))#" value="#HTMLEditFormat(Form[ffname])#" /></cfif></cfloop></cfif>
</cfsavecontent></cfoutput>
<cfscript>
ThisTag.output.Layout = ReplaceNoCase(attributes.config.Layout,  "<form>", ThisTag.output.form);
ThisTag.output.Layout = ReplaceNoCase(ThisTag.output.Layout,  "[ErrorHeader]", ThisTag.output.ErrorHeader);
ThisTag.output.Layout = ReplaceNoCase(ThisTag.output.Layout,  "[Fields]", ThisTag.GeneratedContent);
ThisTag.GeneratedContent = "";
wysifields = "";
</cfscript>
</cfsilent><cfoutput><!--- || DISPLAY OUTPUT || --->#Trim(ThisTag.output.Layout)#<cfif attributes.showReqMarkHint>
	<div class="sebFormReqMarkHint">#attributes.config.ReqMark# = #phrase("required")#</div>
</cfif>
<cf_serve type="js" action="inline">
function seb_addEvent(obj, evType, fn) {if (obj.addEventListener) {obj.addEventListener(evType, fn, true);return true;} else if (obj.attachEvent){var r = obj.attachEvent("on"+evType, fn);return r;} else {return false;}}
function seb_addEventToId(id, evType, fn) {seb_addEvent(document.getElementById(id), evType, fn);}
function seb_setStyleById(i, p, v) {var n = document.getElementById(i);if (n) {
	n.style[p] = v;
}}<cfif attributes.hasOtherFields>
if ( typeof(window['sOtherValues']) == "undefined" ) {sOtherValues = new Object();}
function seb_showHideOther(id,required) {
	var ii = 0;
	var hasOther = false;
	var elementType = "";
	var elementName = "";
	var oOtherInput = 0;
	var name = "";

	if ( document.getElementById(id) && document.getElementById(id).getElementsByTagName('OPTION').length ) {
		var obj = document.getElementById(id);
		//var aOptions = document.getElementsByTagName('OPTION');
		var key = "selected";
	} else {
		var obj = document.getElementById(id + "_set");
		//var aOptions = obj.getElementsByTagName('INPUT');
		var key = "checked";
	}

	for(ii in obj.childNodes) {
		if(obj.childNodes[ii] !== null && (obj.childNodes[ii]["type"] == "checkbox" || obj.childNodes[ii]["type"] == "radio" || obj.childNodes[ii].nodeName == "OPTION")) {
			hasOther = hasOther || ( (obj.childNodes[ii][key] || obj.childNodes[ii].checked ) && obj.childNodes[ii].className == 'sebform-option-other' );
		}
	}

	oOtherInput = document.getElementById(id + '-other');
	name = oOtherInput.name;
	if ( hasOther ) {
		if ( typeof(sOtherValues[id]) != 'undefined' ) {
			oOtherInput.value = sOtherValues[id];
		}
		seb_setStyleById(id + '-otherdiv','display','block');
		seb_setStyleById(id + '-other','display','inline');
		oOtherInput.focus();
		if ( required ) {
			#attributes.objname#[name].required = true;
			//alert('required');
		}
	} else {
		#attributes.objname#[name].required = false;
		sOtherValues[id] = oOtherInput.value;
		seb_setStyleById(id + '-otherdiv','display','none');
		seb_setStyleById(id + '-other','display','none');
		oOtherInput.value = oOtherInput.defaultValue;
	};
}</cfif>
<cfif hasFileField>
/* check extensions function */
function checkExts(field,extensions) {
	var fieldValue = field.value;var arrExtensions = extensions.toLowerCase().split(",");
	var i = 0;var arrFieldValue = fieldValue.toLowerCase().split(".");
	var thisExt = arrFieldValue[arrFieldValue.length-1];
	var missingExt = true;fieldValue = fieldValue.toLowerCase();
	if (fieldValue.length == 0) {missingExt = false;} else {for (i=0; i < arrExtensions.length; i++) {if ( arrExtensions[i].charAt(0) == "." ) {arrExtensions[i] = arrExtensions[i].substring(1, arrExtensions[i].length);}if ( thisExt == arrExtensions[i] ) {missingExt = false;}}}
	
	return missingExt;
}
</cfif>

<cfif attributes.useqFormAPI>
#attributes.objname# = new qForm("#attributes.formname#");
<cfloop index="thisField" from="1" to="#ArrayLen(arrFields)#" step="1">
	<cfset thisName = arrFields[thisField].fieldname>
	<cfif arrFields[thisField].type neq "plaintext">
		<cfif ListFindNoCase(wysytypes,arrFields[thisField].type)>
			<cfset wysifields = ListAppend(wysifields, thisField)>
		</cfif>
		<cfif Len(arrFields[thisField].qformmethods)>
			<cfloop index="thisqFormMethod" list="#arrFields[thisField].qformmethods#" delimiters=";">
				<cfif Len(thisqFormMethod)>
					#attributes.objname#['#thisName#'].#thisqFormMethod#;</cfif></cfloop></cfif><cfif arrFields[thisField].type eq "file" AND Len(arrFields[thisField].extensions)>
					#attributes.objname#['#thisName#'].validateExp("checkExts(document.#attributes.formname#['#thisName#'],'#arrFields[thisField].extensions#')", '#arrFields[thisField].label# must have one of the following extensions: #arrFields[thisField].extensions#');
				<cfelseif arrFields[thisField].type eq "textarea" AND isNumeric(arrFields[thisField].length) AND arrFields[thisField].length gt 0>
					function sebTextareaLength_#arrFields[thisField].id#() {
						var limitField = document.getElementById('#arrFields[thisField].id#');
						var limitNum = #arrFields[thisField].length#;
						if (limitField.value.length > limitNum) {
							limitField.value = limitField.value.substring(0, limitNum);
						} else {
							document.getElementById('#arrFields[thisField].id#-countup').value = limitField.value.length;
						}
					}
					seb_addEventToId('#arrFields[thisField].id#', 'keydown', sebTextareaLength_#arrFields[thisField].id#);
					seb_addEventToId('#arrFields[thisField].id#', 'keyup', sebTextareaLength_#arrFields[thisField].id#);
					document.getElementById('#arrFields[thisField].id#-countspan').style.display = 'inline';
				</cfif>
		</cfif>
		<cfif StructKeyExists(arrFields[thisField],"hasOtherOption") AND arrFields[thisField].hasOtherOption IS true><cfif arrFields[thisField].type EQ "select">
			seb_addEventToId('#arrFields[thisField].id#', 'change', function() {seb_showHideOther('#arrFields[thisField].id#',#arrFields[thisField].requireother#)});
			seb_showHideOther('#arrFields[thisField].id#',#arrFields[thisField].requireother#);
		<cfelse>
			#attributes.objname#['#thisName#'].addEvent('onclick',"seb_showHideOther('#arrFields[thisField].id#',#arrFields[thisField].requireother#)");
			#attributes.objname#['#thisName#'].addEvent('onkeyup',"seb_showHideOther('#arrFields[thisField].id#',#arrFields[thisField].requireother#)");
			seb_showHideOther('#arrFields[thisField].id#',#arrFields[thisField].requireother#);
		</cfif>
	</cfif>
	</cfloop>
	<cfif Len(wysifields)>
		function updateWysis() {
			<cfloop index="thisField" list="#wysifields#">
				<cfif arrFields[thisField].type eq "xstandard">
					document.getElementById('#arrFields[thisField].id#-edit').EscapeUnicode = true;document.getElementById('#arrFields[thisField].id#').value = document.getElementById('#arrFields[thisField].id#-edit').value;
				<cfelse>
					document.getElementById('#arrFields[thisField].id#').value = ha#arrFields[thisField].id#.getHTML();#attributes.objname#.#arrFields[thisField].fieldname#.setValue(ha#arrFields[thisField].id#.getHTML());
				</cfif>
			</cfloop>}
		seb_addEventToId('#attributes.id#','submit',updateWysis);
	</cfif>
</cfif>
</cf_serve>
</cfoutput>
</cfif>

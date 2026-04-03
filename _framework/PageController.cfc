component extends="com.sebtools.component" displayname="Page Controller" {
	// Information: sebtools.com
	me = This;

	public function init(
		struct Caller,
		string path,
		Framework
	) {
		var sArgs = 0;

		Variables.instance = Arguments;

		if ( StructKeyExists(Arguments,"Caller") ) {
			if ( StructKeyExists(Arguments,"path") AND StructKeyExists(Arguments,"path") ) {
				sArgs = {ScriptName: Arguments.path};
				if ( StructKeyExists(Arguments, "Framework") ) {
					sArgs.Framework = Arguments.Framework;
				}

				setScriptName(ArgumentCollection = sArgs);

			}
		}

		return This;
	}

	remote function js_files() returnformat="plain" {
		return "";
	}

	public struct function getDefaultVars(
		required string Title,
		string type = "",
		string filename = "",
		string urlvar = "id"
	) {
		var vars = {};
		var sMe = getMetaData(me);
		var oComponent = me;
		var sCompMeta = 0;
		var vartype = "numeric";
		var temp = "";

		vars.Title = Arguments.Title;
		vars.TitleBase = Arguments.Title;
		vars.TitleExt = "";

		if ( Arguments.type EQ "edit" ) {
			if ( StructKeyExists(oComponent,"getMetaStruct") ) {
				sCompMeta = oComponent.getMetaStruct();
				if ( StructKeyExists(sCompMeta,"property_pktype") AND sCompMeta["property_pktype"] NEQ "complex" ) {
					vartype = sCompMeta["property_pktype"];
				}
			}

			param("URL.#urlvar#",vartype,0);

			temp = LCase(ReplaceNoCase(Arguments.Title," ","_","ALL"));
			if ( ReFindNoCase("^\w+$",temp) ) {
				param("URL.#temp#",vartype,0);
				if ( URL[urlvar] AND NOT URL[temp] ) {
					URL[temp] = URL[urlvar];
				}
			}

			temp = LCase(ReplaceNoCase(Arguments.Title," ","","ALL"));
			if ( ReFindNoCase("^\w+$",temp) ) {
				param("URL.#temp#",vartype,0);
				if ( URL[urlvar] AND NOT URL[temp] ) {
					URL[temp] = URL[urlvar];
				}
			}

			vars.Action = "Add";

			if ( URL[urlvar] GT 0 ) {
				vars.Action = "Edit";
			}
			vars.Title = "#vars.Action# #vars.Title#";

			vars.SebFormAttributes = {};
			vars.SebFormAttributes.CFC_Component = oComponent;
			vars.SebFormAttributes.sendback = true;
			vars.SebFormAttributes.recordid = URL[urlvar];
			vars.SebFields = {};
		} else if ( Arguments.type EQ "list" ) {
			vars.sFilters = {};

			vars.sebTableAttributes = {};
			if ( Len(Arguments.filename) AND findNoCase("-list",Arguments.filename) ) {
				vars.sebTableAttributes.editpage = ReplaceNoCase(Arguments.filename,"-list","-edit");
			} else {
				vars.sebTableAttributes.editpage = "#ListFirst(ListLast(sMe.name,'.'),'-')#-edit.cfm?";
			}

			//vars.sebTableAttributes.label = Arguments.Title;
			vars.sebTableAttributes.CFC_Component = oComponent;
			vars.sebTableAttributes.CFC_GetArgs = vars.sFilters;
			vars.sebTableAttributes.isDeletable = true;

			addURLFilters(vars,"sFilters");
		} else if ( Arguments.type EQ "import" ) {

			vars.Action = "Import";
			vars.Title = "#vars.Action# #vars.Title#";

			vars.SebFormAttributes = {};
			vars.SebFormAttributes.CFC_Component = me;
			vars.SebFormAttributes.sendback = true;
		} else if ( Arguments.type EQ "index" AND isSecuredPage() ) {

			if (
					StructKeyExists(Variables,"ScriptName")
				AND	StructKeyExists(Variables.instance,"Framework")
				AND	StructKeyExists(Variables.instance.Framework,"getProgramFromPath")
				AND	StructKeyExists(Variables.instance.Framework,"getProgramLinksArray")
			) {
				vars.sProgram = Variables.instance.Framework.getProgramFromPath(Variables.ScriptName);
				if ( StructKeyExists(vars.sProgram,"name") ) {
					vars.aLinks = Variables.instance.Framework.getProgramLinksArray(vars.sProgram.name);
					vars.Title = vars.sProgram.name;
				} else {
					vars.aLinks = Variables.instance.Framework.getProgramLinksArray();
				}

				if ( ArrayLen(vars.aLinks) EQ 1 ) {
					go(vars.aLinks[1].link);
				}

			} else {
				vars.aLinks = [];
			}

		}

		return vars;
	}

	public string function getNoAccessURL() {
		var oSecurity = 0;
		var result = "/";

		if (
			hasSecurityService()
			AND
			StructKeyExists(Variables, "ScriptName")
		) {
			oSecurity = getSecurityService();
			if (StructKeyExists(oSecurity, "getNoAccessURL")) {
				result = oSecurity.getNoAccessURL(Variables.ScriptName);
			}
		}

		return result;
	}

	public any function blockAccess() {
		
		go(getNoAccessURL());
		abort;

	}

	public void function checkAccess() {
		
		if ( NOT hasAccess() ) {
			blockAccess();
			abort;
		}

	}

	public boolean function isSecuredPage() {
		var result = false;
		var oSecurity = 0;

		if ( StructKeyExists(Variables, "ScriptName") ) {
			if ( hasSecurityService() ) {
				oSecurity = getSecurityService();
				if ( StructKeyExists(oSecurity, "isSecuredPath") ) {
					result = oSecurity.isSecuredPath(Variables.ScriptName);
					if (!isBoolean(result)) {
						result = false;
					}
				}
			} else {
				result = ( ListFirst(Variables.ScriptName, "/") EQ "admin");
			}
		}

		return result;
	}

	public boolean function hasAccess() {
		var result = true;
		var permissions = "";
		var sProgram = 0;
		var oSecurity = 0;
		var sCompMeta = {};

		if ( hasSecurityService() AND isSecuredPage() ) {
			oSecurity = getSecurityService();

			if ( StructKeyExists(oSecurity,"checkUserAllowed") ) {
				if (
						StructKeyExists(Variables,"ScriptName")
					AND	StructKeyExists(Variables.instance,"Framework")
					AND	StructKeyExists(Variables.instance.Framework,"getProgramFromPath")
				) {
					sProgram = Variables.instance.Framework.getProgramFromPath(Variables.ScriptName);

					if ( StructKeyExists(sProgram,"permissions") AND Len(sProgram.permissions) ) {
						result = oSecurity.checkUserAllowed(sProgram.permissions);
					}
				}

				if ( result AND hasInheritsWithMetaStruct() ) {
					sCompMeta = Variables.this.getMetaStruct();

					if ( StructKeyExists(sCompMeta,"method_security_permissions") ) {
						permissions = invoke(Variables.this,sCompMeta.method_security_permissions);
						result = oSecurity.checkUserAllowed(permissions);
					}
				}
			}

		}

		return result;
	}

	public struct function loadData() {
		var vars = {};

		if (
				hasInheritsWithMetaStruct()
			AND	StructKeyExists(Variables,"ScriptName")
		) {
			vars = getDefaultVars(argumentCollection=getDefaultVarArgs());
		}

		return vars;
	}

	public struct function loadData_File() {
		var vars = {};

		default("URL.file","string","");

		vars.isValidFile = ( Len(URL.file) GT 0 );
		if ( ListFindNoCase(URL.file,"..","/") OR ListFindNoCase(URL.file,"..","\") OR ListFindNoCase(URL.file,"..",",") ) {
			vars.isValidFile = false;
		}

		if ( vars.isValidFile ) {
			vars.FilePath = Variables.Config.getSetting("UploadPath") & URL.file;
			vars.ext = ListLast(URL.file,".");
			vars.isFileFound = FileExists(vars.FilePath);
			vars.isValidFile = vars.isFileFound;

			if ( ListFindNoCase("jpg,gif,png",vars.ext) ) {
				vars.disposition = "inline";
			} else {
				vars.disposition = "attachment";
			}
		}

		return vars;
	}

	public function loadLocalServices(
		required struct VariablesScope,
		required string Services
	) {
		var service = "";

		for ( service in ListToArray(Arguments.Services) ) {
			Arguments.VariablesScope[service] = Application.ServiceFactory.getService(service);
		}

	}

	private struct function getDefaultVarArgs() {
		var pagetype = ListFirst(ListLast(getFileFromPath(Variables.ScriptName),"-"),".");
		var sMetaStruct = Variables.this.getMetaStruct();
		var sResult = {};

		sResult.type = pagetype;
		sResult.title = "";
		sResult.filename = Variables.ScriptName;

		if ( pagetype EQ "list" AND StructKeyExists(sMetaStruct,"label_Plural") ) {
			sResult.title = sMetaStruct.label_Plural;
		} else if ( pagetype EQ "edit" AND StructKeyExists(sMetaStruct,"label_Singular") ) {
			sResult.title = sMetaStruct.label_Singular;
		} else if ( pagetype EQ "import" AND StructKeyExists(sMetaStruct,"label_Plural") ) {
			sResult.title = sMetaStruct.label_Plural;
		}

		return sResult;
	}

	private boolean function hasInheritsWithMetaStruct() {
		var result = (
				StructKeyExists(Variables,"this")
			AND	isObject(Variables.this)
			AND	StructKeyExists(Variables.this,"getMetaStruct")
		);

		return result;
	}

	public function setScriptName(
		required string ScriptName,
		Framework
	) {

		Variables.ScriptName = Arguments.ScriptName;
		setScriptNameInherit(ArgumentCollection=Arguments);

		return This;
	}

	public void function setScriptNameInherit(
		required string ScriptName,
		Framework
	) {
		var sThis = getMetaData(me);
		var sCurrService = getMetaData(Variables.this);
		var oService = Arguments.Framework.getService(Variables.ScriptName);
		
		if (
				StructKeyExists(sCurrService,"path")
			AND	sThis.path EQ sCurrService.Path
			AND	StructKeyExists(Arguments,"Framework")
			AND	StructKeyExists(Arguments.Framework,"getService")
		) {
			var oService = Arguments.Framework.getService(Variables.ScriptName);
			
			if ( isObject(oService) ) {
				setInherits(oService);
			}
		}

	}

	public void function loadExternalVars(
		required string varlist,
		string scope="Application",
		boolean skipmissing="false",
		string inherit=""
	) {
		var varname = "";
		var scopestruct = 0;
		var OriginalScope = Arguments.scope;

		// Scopes that start with a dot are nested within a service.
		if ( Left(Arguments.scope,1) EQ "." AND Len(Arguments.scope) GTE 2 ) {
			// To start, drop the leading dot from the scope name since we know what it is within this conditional block.
			Arguments.scope = Right(Arguments.scope,Len(Arguments.scope)-1);

			// Get it from ServiceFactory if we can.
			if ( Application.Framework.Loader.hasService(Arguments.scope) ) {
				Variables[Arguments.scope] = Application.Framework.Loader.getService(Arguments.scope);
			} else {
				// If not, try to get it from Application scope (may result in an exception).
				Variables[Arguments.scope] = Application[Arguments.scope];
			}
			// Now we can just treat the service we got back as a scope.
			Arguments.scope = "Variables.#Arguments.scope#";
		}

		scopestruct = StructGet(Arguments.scope);

		for ( varname in ListToArray(Arguments.varlist) ) {
			if ( StructKeyExists(scopestruct,varname) ) {
				// Try to get it from the scope.
				Variables[varname] = scopestruct[varname];
			} else if ( StructKeyExists(Application,"Framework") AND Application.Framework.Loader.hasService(varname) ) {
				// Get it from ServiceFactory if we can.
				Variables[varname] = Application.Framework.Loader.getService(varname);
			} else if ( NOT Arguments.skipmissing ) {
				throw(message="#scope#.#varname# is not available.");
			}
		}

		if ( Len(Arguments.inherit) ) {
			if ( isNumeric(Arguments.inherit) AND Arguments.inherit LTE ListLen(Arguments.varlist) ) {
				Arguments.inherit = ListGetAt(Arguments.varlist,Arguments.inherit);
			}
			if ( StructKeyExists(Variables,Arguments.inherit) AND isObject(Variables[Arguments.inherit]) ) {
				setInherits(Variables[Arguments.inherit]);
			}
		}

	}

	/**
	* I send the browser to the specified location.
	*
	* @param location (Optional) The URL to navigate the browser to. Defaults to the No Access URL.
	* @return None
	*/
	remote any function go(string location = "") {
		if ( NOT (StructKeyExists(Arguments, "location") AND Len(Trim(Arguments.location)) ) ) {
			Arguments.location = getNoAccessURL();
		}

		cflocation(url = Arguments.location, addtoken = "no");
	}

	/**
	* I provide a default value if the variable doesn't exist or isn't of the appropriate data type.
	*
	* @param name The variable name to check and set a default value for.
	* @param type The expected data type of the variable.
	* @param dfault The default value to set if the variable doesn't exist or isn't of the appropriate data type.
	* @param vlist (Optional) A list of acceptable values for the variable. Defaults to an empty string.
	* @return None
	*/
	public function default(
		required string name,
		required string type,
		required any dfault,
		string vlist=""
	) {

		Arguments = convertArgNames(Arguments);

		if ( NOT isVarType(Arguments.name, Arguments.type, Arguments.valuelist) ) {
			setVariable(Arguments.name, Arguments.default);
		}
	}

	/**
	* I provide a default value if the variable doesn't exist or isn't of the appropriate data type.
	*
	* @param name The variable name to check and set a default value for.
	* @param type The expected data type of the variable.
	* @param dfault The default value to set if the variable doesn't exist or isn't of the appropriate data type.
	* @param vlist (Optional) A list of acceptable values for the variable. Defaults to an empty string.
	* @return None
	*/
	public any function defaultVar(
		required string name,
		required string type,
		required dfault,
		string vlist = ""
	) {
		
		Arguments = convertArgNames(Arguments);

		if ( NOT isVarType(Arguments.name, Arguments.type, Arguments.valuelist) ) {
			setVariable(Arguments.name, Arguments.default);
		}
	}

	/**
	* Adds URL filters to the specified structure based on certain conditions.
	*
	* @param vars A structure to add the URL filters to.
	* @param structname The name of the structure to which URL filters will be added.
	* @return None
	*/
	public void function addURLFilters(struct vars, string structname) {
		var aFields = 0;
		var ii = 0;

		if ( StructKeyExists(Variables, "this") AND StructKeyExists(Variables.this, "getFieldsArray") ) {
			aFields = Variables.this.getFieldsArray();
			for ( ii = 1; ii <= ArrayLen(aFields); ii++ ) {
				if (
					StructKeyHasLen(aFields[ii], "name")
					AND
					StructKeyHasLen(aFields[ii], "subcomp")
					AND
					StructKeyHasLen(aFields[ii], "urlvar")
				) {
					addURLFilter(
						vars = vars,
						structname = structname,
						urlvar = aFields[ii].urlvar,
						Comp = aFields[ii].subcomp,
						key = aFields[ii].name,
						TitleJoin = ( StructKeyExists(aFields[ii], "TitleJoin") AND Len(aFields[ii].TitleJoin) ) ? aFields[ii].TitleJoin : ""
					);
				}
			}
		}
	}

	/**
	* Adds a URL filter to the specified structure based on provided Arguments.
	*
	* @param vars The Variables scope of the page.
	* @param structname The name of the structure into which to insert data.
	* @param urlvar The name of the URL variable to use.
	* @param key The name of the key to add to the structure.
	* @param Comp The name of the component to use.
	* @param Method A method that will return a string to add to the title. A value will be added to the structure only if this returns a non-empty string. (default: "getLabelFieldValue")
	* @param TitleJoin The word to go between the title and the word returned by the method. Alternately, a string containing [Title] and [Label] that will be used for the title (taking [Title] as a placeholder for the original title and [Label] as the string returned from the method). (default: "for")
	* @return None
	*/
	public void function addURLFilter(
		struct vars,
		string structname,
		string urlvar,
		string key,
		any Comp,
		string Method = "getLabelFieldValue",
		string TitleJoin = "for"
	) {
		var label = "";


		// If no url val exists, use the struct key
		if ( NOT ( StructKeyExists(Arguments,"urlvar") AND Len(Arguments.urlvar) ) ) {
			Arguments.urlvar = Arguments.key;
		}

		// Make sure struct exists
		if ( NOT StructKeyExists(Arguments.vars,Arguments.structname) ) {
			Arguments.vars[Arguments.structname] = {};
		}

		// Convert comp string to object
		if ( isSimpleValue(Arguments.Comp) ) {
			if ( StructKeyExists(Variables,Arguments.comp) AND isObject(Variables[Arguments.comp]) ) {
				Arguments.comp = Variables[Arguments.comp];
			} else if ( StructKeyExists(Variables,"this") AND StructKeyExists(Variables.this,"getServiceComponent") ) {
				Arguments.comp = Variables.this.getServiceComponent(Arguments.comp);
			}
		}

		if ( NOT ( StructKeyExists(Arguments.vars,"sebTableAttributes") ) ) {
			Arguments.vars.sebTableAttributes = {};
		}
		if ( NOT ( StructKeyExists(Arguments.vars.sebTableAttributes,"urlvars") ) ) {
			Arguments.vars.sebTableAttributes.urlvars = "";
		}
		if ( NOT ( StructKeyExists(Arguments.vars.sebTableAttributes,"CFC_GetArgs") ) ) {
			Arguments.vars.sebTableAttributes.CFC_GetArgs = {};
		}

		if (
				StructKeyExists(URL,Arguments.urlvar)
			AND	isSimpleValue(URL[Arguments.urlvar])
			AND	Len(URL[Arguments.urlvar])
			AND	URL[Arguments.urlvar] NEQ 0
		) {
			if ( Len(Arguments.method) ) {
				label = invoke(
					Arguments.comp,
					Arguments.method,
					{"1":URL[Arguments.urlvar]}
				);
			} else {
				label = URL[Arguments.urlvar];
				if ( isDate(label) ) {
					label = DateFormat(label,"mmmm d, yyyy");
				} else {
					label = HTMLEditFormat(label);
				}
			}
			//label = Arguments.comp.getLabelFieldValue(URL[Arguments.urlvar]);
			if ( Len(label) ) {
				if ( NOT StructKeyExists(Arguments.vars,"TitleBase") ) {
					Arguments.vars.TitleBase = Arguments.vars.Title;
				}
				if ( NOT StructKeyExists(Arguments.vars,"TitleExt") ) {
					Arguments.vars.TitleExt = "";
				}
				if ( Arguments.TitleJoin CONTAINS "[title]" AND Arguments.TitleJoin CONTAINS "[label]" ) {
					Arguments.vars.Title = ReplaceNoCase(Arguments.TitleJoin,"[title]",Arguments.Title);
					Arguments.vars.Title = ReplaceNoCase(Arguments.TitleJoin,"[label]",label);
				} else {
					if ( isDate(label) ) {
						Arguments.vars.TitleExt = "#Arguments.vars.TitleExt# #Arguments.TitleJoin# #label#";
					} else {
						Arguments.vars.TitleExt = "#Arguments.vars.TitleExt# #Arguments.TitleJoin# ""#label#""";
					}
					Arguments.vars.Title = "#Arguments.vars.TitleBase# #Arguments.vars.TitleExt#";
				}
				Arguments.vars[Arguments.structname][Arguments.key] = URL[Arguments.urlvar];
				StructAppend(Arguments.vars.sebTableAttributes.CFC_GetArgs,Arguments.vars[Arguments.structname],true);
			}
			Arguments.vars.sebTableAttributes.urlvars = ListAppend(Arguments.vars.sebTableAttributes.urlvars,Arguments.urlvar);
		}

	}

	/**
	* Returns an array of fields based on provided Arguments.
	*
	* @param transformer The transformer object to be used. (default: Arguments[1] if present)
	* @return Array of fields.
	*/
	public array function getFieldsArray() {
		var aResult = [];

		if ( StructKeyExists(Arguments, "1") AND NOT StructKeyExists(Arguments, "transformer" )) {
			Arguments["transformer"] = Arguments[1];
		}

		if ( isThisValidComp() ) {
			try {
				aResult = Variables.this.getFieldsArray(argumentCollection = Arguments);
			} catch (any e) {
			}
		}

		return aResult;
	}

	/**
	* Returns a struct of fields based on provided Arguments.
	*
	* @param transformer The transformer object to be used. (default: Arguments[1] if present)
	* @return Struct of fields.
	*/
	public struct function getFieldsStruct() {
		var sResult = {};

		if ( StructKeyExists(Arguments, "1") AND NOT StructKeyExists(Arguments, "transformer") ) {
			Arguments["transformer"] = Arguments[1];
		}

		if ( isThisValidComp())  {
			try {
				sResult = Variables.this.getFieldsStruct(argumentCollection = Arguments);
			} catch (any e) {
			}
		}

		return sResult;
	}

	public struct function getMetaStruct() {
		var sResult = {};

		if ( isThisValidComp())  {
			try {
				sResult = Variables.this.getMetaStruct(argumentCollection=Arguments);
			} catch (any e) {
			}
		}

		return sResult;
	}

	public function getParentComponent() {

		if ( isThisValidComp() ) {
			return Variables.this.getParentComponent(argumentCollection=Arguments);
		}
	}

	/**
	* Provides a default value if the variable doesn't exist or isn't of the appropriate data type.
	*
	* @param name The name of the variable to check.
	* @param type The expected data type of the variable.
	* @param dfault The default value to assign if the variable doesn't exist or isn't of the expected data type.
	* @param vlist A string containing a list of acceptable values.
	* @return None
	*/
	public any function param(
		required string name,
		required string type,
		required dfault,
		string vlist = ""
	) {

		Arguments = convertArgNames(Arguments);

		if ( NOT isVarType(Arguments.name, Arguments.type, Arguments.valuelist) ) {
			setVariable(Arguments.name, Arguments.default);
		}

	}

	/**
	* Redirects the browser if the variable doesn't exist or isn't of the appropriate data type.
	*
	* @param name The name of the variable to check.
	* @param type The expected data type of the variable.
	* @param redirect The URL to redirect to if the variable doesn't exist or isn't of the expected data type. (optional)
	* @param vlist A string containing a list of acceptable values.
	* @return None
	*/
	public any function require(
		required string name,
		required string type,
		string redirect,
		string vlist = ""
	) {

		Arguments = convertArgNames(Arguments);

		if ( NOT isVarType(Arguments.name, Arguments.type, Arguments.valuelist) ) {
			if ( StructKeyExists(Arguments, "redirect") ) {
				go(Arguments.redirect);
			} else {
				go();
			}
		}

	}

	/**
	* Sets a component that the page controller should attempt to effectively inherit (by use of onMissingMethod).
	*
	* @param component The component to effectively inherit from.
	* @return None
	*/
	public any function setInherits(required component) {
		var key = "";
		var me = {};

		if ( isSimpleValue(Arguments.component) AND StructKeyExists(Variables, Arguments.component) ) {
			Arguments.component = Variables[Arguments.component];
		}

		if ( isObject(Arguments.component) ) {
			Variables.this = Arguments.component;
			me["inherits"] = Arguments.component;
			for ( key in Variables.this ) {
				if ( isObject(Variables.this[key]) AND NOT StructKeyExists(me, key) ) {
					me[key] = Variables.this[key];
				}
			}
		}
	}

	public any function getInherits() {
		var inherits = {};
		if (Variables.keyExists("this") AND isObject(Variables.this)) {
			inherits = Variables.this;
		}
		return inherits;
	}

	/**
	* I check if the given variable both exists and is the appropriate datatype.
	*
	*/
	private boolean function isVarType(
		required string name,
		required string type,
		string vlist=""
	) {
		var result = false;
		var varval = 0;

		Arguments = convertArgNames(Arguments);

		if ( isDefined(Arguments.name) ) {
			varval = evaluate(Arguments.name);
			switch (Arguments.type) {
				case "array":
						result = isArray(varval);
					break;
				case "boolean":
						result = isBoolean(varval);
					break;
				case "date":
						result = isDate(varval);
					break;
				case "integer":
						if ( Val(varval) GT 0 AND NOT ListLen(varval) GT 1 ) {
							varval = Val(varval);
							setVariable(Arguments.name, Val(varval));
						}
						result = (isNumeric(varval) AND int(varval) EQ varval);
						if (varval GT (2^31)) {
							result = false;
						}
					break;
				case "numeric":
						if ( Val(varval) GT 0 AND NOT ListLen(varval) GT 1 ) {
							varval = Val(varval);
							setVariable(Arguments.name, Val(varval));
						}
						result = isNumeric(varval);
					break;
				case "query":
						result = isQuery(varval);
					break;
				case "string":
						result = isSimpleValue(varval);
					break;
				case "struct":
						result = isStruct(varval);
					break;
				case "UUID":
						// Thanks to: http://www.monochrome.co.uk/blog/2004/09/06/isuuid
						result = ( isSimpleValue(varval) AND REFindNoCase("^[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{16}$", varval) );
					break;
				case "GUID":
				case "idstamp":
						// Thanks to: http://www.robgonda.com/blog/index.cfm/2007/2/4/ColdFusion-Vs-SQL-UUID
						result = ( isSimpleValue(varval) AND REFindNoCase("^[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}$", varval) );
					break;
			}

			// If a value list is passed, make sure value is in it
			if ( result AND Len(Arguments.valuelist) AND isSimpleValue(varval) AND NOT ListFindNoCase(Arguments.valuelist,varval) ) {
				result = false;
			}
		}

		return result;
	}

	private boolean function isThisValidComp() {
		var result = false;
		var sMeta = 0;

		// Variables.this is valid if it is a component
		if (
				StructKeyExists(Variables,"this")
			AND	isObject(Variables.this)
		) {
			sMeta = getMetaData(Variables.this);
			result = true;
			// So long as that component doesn't extend this one (because then we put ourselves in an endless loop)
			if ( StructKeyExists(sMeta,"extends") AND StructKeyExists(sMeta.extends,"name") ) {
				while ( StructKeyExists(sMeta, "extends") ) {
					if (sMeta.name CONTAINS "_framework.PageController") {
						result = false;
						break;
					}
					sMeta = sMeta.extends;
				}
			}
		}

		return result;
	}

	public function getSecurityService(string type) {

		if ( hasSecurityService() ) {
			return Variables.instance.Framework.getSpecialService("Security");
		}
	}

	public boolean function hasSecurityService() {
		var result = (
				StructKeyExists(Variables,"instance")
			AND	StructKeyExists(Variables.instance,"Framework")
			AND	StructKeyExists(Variables.instance.Framework,"getSpecialService")
			AND	StructKeyExists(Variables.instance.Framework,"hasSpecialService")
			AND	Variables.instance.Framework.hasSpecialService("Security")
		);

		return result;
	}

	private struct function StructFromArgs() {
		var sTemp = 0;
		var sResult = {};
		var key = "";

		if ( ArrayLen(Arguments) EQ 1 AND isStruct(Arguments[1]) ) {
			sTemp = Arguments[1];
		} else {
			sTemp = Arguments;
		}

		// set all Arguments into the return struct
		for ( key in sTemp ) {
			if ( StructKeyExists(sTemp, key) ) {
				sResult[key] = sTemp[key];
			}
		}

		return sResult;
	}

	public function onMissingMethod() {
		var result = 0;
		var method = Arguments.missingMethodName;
		var args = {};
		var isValid = false;

		args = Arguments.missingMethodArguments;

		if ( isThisValidComp() ) {
			// Method is valid if it exists in component
			if ( StructKeyExists(Variables.this,method) ) {
				isValid = true;
			}
			// Method is not valid unless it is acess of "remote" or "public"
			if (
				NOT (
						StructKeyExists(Variables.this,method)
					AND	StructKeyExists(Variables.this[method],"access")
					AND	(
								Variables.this[method].access EQ "remote"
							OR	Variables.this[method].access EQ "public"
							OR	Variables.this[method].access EQ 0
						)
				)
			) {
				isValid = false;
			}
			if ( StructKeyExists(Variables.this,"onMissingMethod") ) {
				isValid = true;
			}
			// Remotely called method must be access="remote"
			/*
			if ( StructKeyExists(URL,"method") AND URL.method EQ method ) {
				if (
					NOT (
							StructKeyExists(Variables.this[method],"access")
						AND	Variables.this[method].access EQ "remote"
					)
				) {
					isValid = false;
				}
			}
			*/
		} else {
			isValid = false;
		}

		if ( StructKeyExists(args,"isPageControllerMissingMethodHandler") ) {
			isValid = false;
		}

		if ( isValid ) {
			args["isPageControllerMissingMethodHandler"] = true;
			result = invoke(Variables.this,method,args);
		} else {
			throw(message="The method #Arguments.missingMethodName# was not found in component #getMetaData(this).name#",detail=" Ensure that the method is defined, and that it is spelled correctly.");
		}

		if ( isDefined("result") ) {
			return result;
		}
	}

	//Getting around inability to name arguments "valuelist" in cfscript.
	private struct function convertArgNames(args) {

		if ( NOT StructKeyHasLen(Arguments.args,"default") ) {
			Arguments.args["default"] = StructKeyHasLen(Arguments.args,"dfault") ? Arguments.args["dfault"] : "";
		}

		if ( NOT StructKeyHasLen(Arguments.args,"valuelist") ) {
			Arguments.args["valuelist"] = StructKeyHasLen(Arguments.args,"vlist") ? Arguments.args["vlist"] : "";
		}

		return Arguments.args;
	}

}

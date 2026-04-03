<cfcomponent DisplayName="Service Factory" output="no">
<cfscript>
public function init(
	struct Config,
	string Components
) {
	var BeginTime = getTickCount();

	Variables.UUID = CreateUUID();
	Variables.cache = {};
	Variables.metadata = {};
	Variables.sConfig = {};
	Variables.xComponents = XmlNew();
	Variables.xLCaseComponents = XmlNew();
	Variables.sScope = {};
	Variables.sInternalCache = {};

	Variables.attorder = "name,component,config,arg";

	if ( StructKeyExists(Arguments,"Config") ) {
		loadConfig(Arguments.Config);
	}

	if ( StructKeyExists(Arguments,"Components") ) {
		loadXml(Arguments.Components);
	}

	// Just for backwards compatibility with AppLoader
	This.getComponentsXML = getXml();
	This["register"] = registerServices;

	Variables.LoadTime = getTickCount() - BeginTime;

	loadServiceFactory();
	
	return This;
}

/**
* I indicate if the given component would be refreshed based on the given list.
*/
public boolean function checkRefresh(
	required string components,
	required string refresh
) {
	var result = false;
	var comp = "";
	var dependants = "";

	if ( isBoolean(Arguments.refresh) ) {
		return Arguments.refresh;
	} else if ( Len(Arguments.refresh) ) {
		// See if the component is in the list itself.
		for ( comp in ListToArray(Arguments.Components) ) {
			if ( ListFindNoCase(Arguments.refresh,comp) ) {
				return True;
			}
		}
		dependants = getDependants("CompWithComp2",true);
		for ( comp in ListToArray(Arguments.Components) ) {
			if ( ListFindNoCase(dependants,comp) ) {
				return True;
			}
		}
	}

	return result;
}

/**
* I return the requested config value.
*/
public function getConfig(string name) {
	
	if ( StructKeyExists(Variables,"oConfig") ) {
		if ( StructKeyExists(Arguments,"name") ) {
			return Variables.oConfig.getSetting(Arguments.name);
		} else { 
			return Variables.oConfig.dump();
		}
	} else { 
		if ( StructKeyExists(Arguments,"name") ) {
			return Variables.sConfig[Arguments.name];
		} else {
			return Variables.sConfig;
		}
	}

}

/**
* I tell when the file for a service was last updated.
*/
public date function getFileLastUpdated(string FilePath) {
	// Thanks Kevan Stannard! http://blog.stannard.net.au/2006/10/03/getting-a-files-timestamp-using-coldfusion/

	var fileObj = CreateObject("java","java.io.File").init(Arguments.FilePath);
	var result = CreateObject("java","java.util.Date").init(fileObj.lastModified());

	return result;
}

/**
* I return the XML used to define the components.
*/
public function getXml() {
	return Variables.xComponents;
}

/**
* I load up the requested service component if it is defined.
*/
public function loadService(string ServiceName) {
	var result = true;

	if ( NOT StructKeyExists(Variables.cache,Arguments.ServiceName) ) {
		if ( hasService(Arguments.ServiceName) ) {
			getService(Arguments.ServiceName);
		} else {
			result = false;
		}
	}

	return result;
}

/**
* I load the component information from XML.
*/
public function loadXml(string ComponentsXml) {
	var CompXml = "";

	if ( NOT isXml(Arguments.ComponentsXml) ) {
		if ( FileExists(Arguments.ComponentsXml) ) {
			try {
				Arguments.ComponentsXml = FileRead(Arguments.ComponentsXml)
			} catch ( any err ) {
				throwError("Unable to read the file for loadXml.","loadXml:UnableToReadFile");
			}
			if ( NOT isXml(Arguments.ComponentsXml) ) {
				throwError("The file path for loadXml must point to a file with valid XML.","loadXml:FileNotXml");
			}
		} else {
			throwError("The loadXml method of ServiceFactory requires an XML string or the path to an XML file.","loadXml:NoXmlNoFile");
		}
	}

	// Assert: Should be no way to get this far without valid XML
	Variables.xComponents = XmlParse(Arguments.ComponentsXml);
	Variables.xLCaseComponents = XmlParse(LCase(Arguments.ComponentsXml));

}

public function callMethod(
	required string component,
	required string method,
	required struct args
) {
	var comp = Arguments.component;
	var meth = Arguments.method;
	var sArgs = Arguments.Args;
	var result = 0;
	var isService = true;
	var oService = 0;

	StructDelete(sArgs,"component");
	StructDelete(sArgs,"method");
	StructDelete(sArgs,"arguments");

	// Just to make sure the component is loaded, if it exists
	isService = loadService(comp);

	if ( isService ) {
		oService = getService(comp);
		if ( StructKeyExists(oService,meth) ) {
			result = invoke(
				oService,
				meth,
				sArgs
			);

			if ( isDefined("result") ) {
				return result;
			}
		}
	}

}

/**
* I disconnect Service Factory from the scope.
*/
public function ditchScope() {
	var key = "";

	for ( key in Variables.cache ) {
		StructDelete(Variables.sScope,key);
	}

	Variables.sScope = {};

}

/**
* I return all of the service components as a structure.
*/
public struct function seedServices() {
	
	if ( StructKeyExists(Variables,"DateSeededBegin") AND NOT StructKeyExists(Variables,"DateSeededEnd") ) {
		// If Service Factory is loading all services, single thread the request.
		writeOutput("Site is currently loading. Please check back in a few seconds...");
		abort;
	}

	if ( NOT StructKeyExists(Variables,"DateSeededEnd") ) {
		Variables.DateSeededBegin = now();
		try {
			getAllServices();
		} catch ( any e ) {
			StructDelete(Variables,"DateSeededBegin");
			rethrow;
		}
		Variables.DateSeededEnd = now();
	}

	return Variables.cache;
}

/**
* I return all of the service components as a structure.
*/
public struct function getAllServices() {
	var ii = 0;
	var xComponent = 0;

	lock name="#getLockNamePrefix()#:GetAllServices" timeout="600" {
		for ( ii=1; ii LTE ArrayLen(Variables.xComponents.site.components.component); ii++ ) {
			xComponent = Variables.xComponents.site.components.component[ii];
			if ( StructKeyExists(xComponent.XmlAttributes,"name") ) {
				getService(xComponent.XmlAttributes["name"]);
			}
		}
	}

	return Variables.cache;
}

/**
* I return all of the service components as a structure.
*/
public struct function getAlwaysServices() {
	var ii = 0;
	var xComponent = 0;

	lock name="#getLockNamePrefix()#:GetAllServices" timeout="300" {
		for ( ii=1; ii LTE ArrayLen(Variables.xComponents.site.components.component); ii++ ) {
			xComponent = Variables.xComponents.site.components.component[ii];
			if (
					StructKeyExists(xComponent.XmlAttributes,"name")
				AND	StructKeyExists(xComponent.XmlAttributes,"always")
				AND	xComponent.XmlAttributes.always IS true
			) {
				getService(xComponent.XmlAttributes["name"]);
			}
		}
	}

	return Variables.cache;
}
</cfscript>

<cffunction name="getService" access="public" returntype="any" output="no" hint="I return the requested service component.">
	<cfargument name="ServiceName" type="string" required="yes">

	<cfset var axServices = 0>
	<cfset var sArgs = 0>
	<cfset var doLoad = true>
	<cfset var doLoadTemp = true>
	<cfset var oService = 0>
	<cfset var BeginTime = 0>
	<cfset var EndTime = 0>
	<cfset var sObserverArgs = 0>
	<cfset var xArgument = 0>

	<cfif Arguments.ServiceName EQ "ServiceFactory">
		<cfset loadServiceFactory()>
		<cfreturn This>
	</cfif>

	<cfif Len(Trim(Arguments.ServiceName)) AND NOT StructKeyExists(Variables.cache,Arguments.ServiceName)>
		<cfset axServices = XmlSearch(Variables.xComponents,"//component[translate(@name,'ABCDEFGHIJKLMNOPQRSTUVWXYZ','abcdefghijklmnopqrstuvwxyz')='#LCase(Arguments.ServiceName)#']")>
			<cfif ArrayLen(axServices) AND StructKeyExists(axServices[1].XmlAttributes,"path") AND Len(axServices[1].XmlAttributes["path"])>
			<cfset Variables.cache[Arguments.ServiceName] = CreateObject("component",axServices[1].XmlAttributes["path"])>
			<!--- Make Init Arguments --->
			<cfset sArgs = StructNew()>
			<cfif StructKeyExists(axServices[1],"argument")>
				<cfloop array="#axServices[1].argument#" index="xArgument">
					<!--- Separate variable so that we won't have to worry about a short circuit --->
					<cfset doLoadTemp = makeInitArg(Arguments.ServiceName,sArgs,xArgument.XmlAttributes)>
					<cfset doLoad = doLoad AND doLoadTemp>
				</cfloop>
			</cfif>
			<cfif doLoad>

				<!--- Notify Observer (if available) --->
				<cfif StructKeyExists(Variables.cache,"Observer") AND StructKeyExists(Variables.cache["Observer"],"announceEvent")>
					<cfset sObserverArgs = StructNew()>
					<cfset sObserverArgs["ServiceName"] = Arguments.ServiceName>
					<cftry>
						<cfset Variables.cache.Observer.announceEvent(EventName="ServiceFactory:beforeLoadService",Args=sObserverArgs)>
					<cfcatch>
					</cfcatch>
					</cftry>
				</cfif>

				<!--- Initialize service (and track init time) --->
				<cfset BeginTime = getTickCount()>
				<cfset oService = initService(ServiceName=Arguments.ServiceName,sArgs=sArgs)>
				<cfset EndTime = getTickCount()>

				<cfset storeServiceReference(Arguments.ServiceName,oService)>
				<cfset Variables.metadata[Arguments.ServiceName]["DateLoaded"] = now()>
				<cfset Variables.metadata[Arguments.ServiceName]["LoadTime"] = EndTime - BeginTime>

				<!--- Notify Observer (if available) --->
				<cfif StructKeyExists(Variables.cache,"Observer") AND StructKeyExists(Variables.cache["Observer"],"announceEvent")>
					<cfset sObserverArgs = StructNew()>
					<cfset sObserverArgs["ServiceName"] = Arguments.ServiceName>
					<cfset sObserverArgs["Service"] = Variables.cache[Arguments.ServiceName]>
					<cfset sObserverArgs["Meta"] = Variables.metadata[Arguments.ServiceName]>
					<cfset Variables.cache.Observer.announceEvent(EventName="ServiceFactory:loadService",Args=sObserverArgs)>
				</cfif>

			<cfelse>
				<!--- If loading of component was skipped, ditch all references to it so that no stale references will be used. --->
				<cfset StructDelete(Variables.cache,Arguments.ServiceName)>
				<cfset StructDelete(This,Arguments.ServiceName)>
				<cfset StructDelete(Variables.sScope,Arguments.ServiceName)>
				<cfset StructDelete(Variables.metadata,Arguments.ServiceName)>
				<cfreturn>
			</cfif>
		<cfelse>
			<cfset throwError("Unable to find service '#Arguments.ServiceName#'.")>
		</cfif>
	</cfif>

	<cfreturn Variables.cache[Arguments.ServiceName]>
</cffunction>

<cffunction name="getServiceByPath" access="public" returntype="any" output="no" hint="I return service for the given path.">
	<cfargument name="Path" type="string" required="no">

	<cfset var oResult = 0>
	<cfset var sService = 0>

	<cfif hasServicePath(Arguments.Path)>
		<cfset oResult = getService(getServiceNameByPath(Arguments.Path))>
		<cfreturn oResult>
	</cfif>

	<cfset oResult = CreateObject("component",Arguments.Path)>
	<cfset sService = getMetaData(oResult.init)>

	<cfif
				StructKeyExists(oResult,"init")
			AND	NOT ArrayLen(sService["Parameters"])
			AND NOT (
						StructKeyExists(oResult,"Properties")
					AND	ArrayLen(oResult["Properties"])
				)
	>
		<cfreturn oResult>
	<cfelse>
		<cfset throwError(Message="Service Factory was unable to instantiate the service for #Arguments.Path#. It either has properties, or no init method that doesn't have arguments.")>
	</cfif>

	<cfreturn oResult>
</cffunction>

<cffunction name="getServiceInfo" access="public" returntype="struct" output="no" hint="I return information about the requested service component.">
	<cfargument name="ServiceName" type="string" required="no">
	<cfargument name="WithLastUpdated" type="boolean" default="false">

	<cfset var sResult = 0>

	<cfset getService(Arguments.ServiceName)>

	<cfset sResult = StructCopy(Variables.metadata[Arguments.ServiceName])>
	<cfif Arguments.WithLastUpdated>
		<cfset sResult["LastUpdated"] = getServiceLastUpdated(Arguments.ServiceName)>
	</cfif>

	<cfreturn sResult>
</cffunction>

<cffunction name="getServiceLastUpdated" access="public" returntype="date" output="no" hint="I tell when the file for a service was last updated.">
	<cfargument name="ServiceName" type="string" required="no">

	<cfset getService(Arguments.ServiceName)>

	<cfif Arguments.ServiceName EQ "ServiceFactory" AND NOT StructKeyExists(Variables.metadata,Arguments.ServiceName)>
		<cfreturn getFileLastUpdated(getCurrentTemplatePath())>
	</cfif>

	<cfreturn getFileLastUpdated(Variables.metadata[Arguments.ServiceName].Path)>
</cffunction>

<cffunction name="getServicesMeta" access="public" returntype="struct" output="no" hint="I return internal metadata about services (without file updated dates).">

	<cfreturn Variables.metadata>
</cffunction>

<cffunction name="getServiceNameByPath" access="public" returntype="string" output="no" hint="I return the name of the service with the given path.">
	<cfargument name="Path" type="string" required="no">

	<cfset var result = "">
	<cfset var axServices = 0>

	<cfset axServices = XmlSearch(Variables.xLCaseComponents,"//component[@name][@path='#LCase(Arguments.Path)#']")>
	<cfif ArrayLen(axServices) EQ 1>
		<cfreturn axServices[1].XmlAttributes["name"]>
	</cfif>

	<cfset throwError("Unable to find service path: #Arguments.Path#")>

	<cfreturn False>
</cffunction>

<cffunction name="getServicesArray" access="public" returntype="array" output="no" hint="I return all of the service components as an Array.">

	<cfset var ii = 0>
	<cfset var xComponent = 0>
	<cfset var ServiceName = "">
	<cfset var aResult = ArrayNew(1)>
	<cfset var sService = 0>
	<cfset var xLocalComponents = 0><!--- So that we can copy to local scope in case the value changes while we are looking at it. --->

	<!--- The services array won't change unless more components are loaded, so cache it. --->
	<cfif NOT StructKeyExists(Variables.sInternalCache,"aServices")>
		<cflock name="#getLockNamePrefix()#:getServicesArray" timeout="300">
			<!--- Variable could have gotten set while waiting for lock. --->
			<cfif NOT StructKeyExists(Variables.sInternalCache,"aServices")>
				<cfset xLocalComponents = Variables.xComponents>
				<cfif StructKeyExists(xLocalComponents,"site") AND StructKeyExists(xLocalComponents.site,"components")>
					<cfloop index="ii" from="1" to="#ArrayLen(xLocalComponents.site.components.component)#">
						<cfset xComponent = xLocalComponents.site.components.component[ii]>
						<cfif StructKeyExists(xComponent.XmlAttributes,"name")>
							<cfset ServiceName = xComponent.XmlAttributes["name"]>
							<cfset getService(ServiceName)>
							<cfif StructKeyExists(Variables.cache,ServiceName)>
								<cfset sService = StructNew()>
								<cfset sService["name"] = ServiceName>
								<cfset ArrayAppend(aResult,sService)>
							</cfif>
						</cfif>
					</cfloop>
				</cfif>
				<cfset Variables.sInternalCache.aServices = aResult>
			</cfif>
		</cflock>
	</cfif>

	<cfreturn Variables.sInternalCache.aServices>
</cffunction>

<cffunction name="getSpecialService" access="public" returntype="any" output="no">
	<cfargument name="type" type="string" required="true">

	<cfset var oResult = 0>
	<cfset var ServiceName = getSpecialServiceName(Arguments.type)>

	<cfif Len(ServiceName)>
		<cfset oResult = getService(ServiceName)>
	</cfif>

	<cfreturn oResult>
</cffunction>

<cffunction name="getSpecialServiceName" access="public" returntype="any" output="no">
	<cfargument name="type" type="string" required="true">

	<cfset var axSpecialComponents = 0>
	<cfset var ii = 0>
	<cfset var service = "">

	<cfif NOT StructKeyExists(Variables.sInternalCache,"sSpecialsNames")>
		<cflock name="#getLockNamePrefix()#:sSpecialsNames:#Arguments.type#" timeout="20">
			<!--- Variable could have gotten set while waiting for lock. --->
			<cfif NOT StructKeyExists(Variables.sInternalCache,"sSpecialsNames")>
				<cfset Variables.sInternalCache["sSpecialsNames"] = StructNew()>
				<cfset axSpecialComponents = XmlSearch(variables.xLCaseComponents,"//component[string-length(@name)>0][string-length(@special)>0]")>
				<cfloop index="ii" from="1" to="#ArrayLen(axSpecialComponents)#">
					<cfset Variables.sInternalCache["sSpecialsNames"][axSpecialComponents[ii].XmlAttributes["special"]] = axSpecialComponents[ii].XmlAttributes["name"]>
				</cfloop>
			</cfif>
		</cflock>
	</cfif>

	<cfif StructKeyExists(Variables.sInternalCache["sSpecialsNames"],Arguments.type)>
		<cfset service = Variables.sInternalCache["sSpecialsNames"][Arguments.type]>
	</cfif>

	<cfreturn service>
</cffunction>

<cffunction name="getStaleServices" access="public" returntype="struct" output="no" hint="I return a structure of services for which the files have changed since they were instantiated.">

	<cfset var sResult = StructNew()>
	<cfset var comp = "">

	<cfloop item="comp" collection="#Variables.cache#">
		<cfif getServiceLastUpdated(comp).getTime() GT Variables.metadata[comp].DateLoaded.getTime()>
			<cfset sResult[comp] = Variables.cache[comp]>
		</cfif>
	</cfloop>

	<cfreturn sResult>
</cffunction>

<cffunction name="handleError" access="public" returntype="void" output="no" hint="I handle errors from missing services by reloading them.">
	<cfargument name="Exception" type="struct" required="yes">

	<cfset var isMissingServiceError = StructKeyExists(Exception,"Message") AND REFindNoCase("^Element \w[\d\w\.]* is undefined in a Java object of type class",Exception.Message)>
	<cfset var ServiceName = "">

	<cfif isMissingServiceError>
		<cfif StructKeyExists(Exception,"Element")>
			<cfset ServiceName = Exception.Element>
		<cfelse>
			<cfset ServiceName = Trim(REReplaceNoCase(REReplaceNoCase(Exception.Message,"^Element ","")," is undefined.*",""))>
		</cfif>

		<!--- Handle "Factory" reference --->
		<cfset ServiceName = ReReplaceNoCase(ServiceName,"^Factory\.","")>

		<cfset ServiceName = ListFirst(ServiceName,".")>

		<cfif Len(ServiceName) AND hasService(ServiceName)>
			<cfset loadService(ServiceName)>
			<cfset storeServiceReference(ServiceName,getService(ServiceName))>
		</cfif>

	</cfif>

</cffunction>

<cffunction name="hasConfig" access="public" returntype="boolean" output="no" hint="I indicate if the given service exists (or could exist).">
	<cfargument name="name" type="string" required="yes">

	<cfif StructKeyExists(Variables,"oConfig")>
		<cfreturn Variables.oConfig.exists(Arguments.name)>
	<cfelse>
		<cfreturn StructKeyExists(Variables.sConfig,Arguments.name)>
	</cfif>
</cffunction>

<cffunction name="hasService" access="public" returntype="boolean" output="no" hint="I indicate if the given service exists (or could exist).">
	<cfargument name="ServiceName" type="string" required="no">

	<cfset var result = false>
	<cfset var axServices = 0>

	<cfif Arguments.ServiceName EQ "ServiceFactory">
		<cfreturn True>
	</cfif>

	<cfif StructKeyExists(Variables.cache,Arguments.ServiceName)>
		<cfreturn true>
	</cfif>

	<cfset axServices = XmlSearch(Variables.xLCaseComponents,"//component[@name='#LCase(Arguments.ServiceName)#']")>
	<cfif ArrayLen(axServices)>
		<cfreturn true>
	</cfif>

	<cfreturn result>
</cffunction>

<cffunction name="hasServiceLoaded" access="public" returntype="boolean" output="no" hint="I indicate if the given service is already loaded.">
	<cfargument name="ServiceName" type="string" required="no">

	<cfreturn StructKeyExists(Variables.cache,Arguments.ServiceName)>
</cffunction>

<cffunction name="hasServicePath" access="public" returntype="boolean" output="no" hint="I indicate if the given service path is defined once (and only once).">
	<cfargument name="Path" type="string" required="no">

	<cfset var result = false>
	<cfset var axServices = 0>

	<cfif Arguments.Path EQ "ServiceFactory">
		<cfreturn True>
	</cfif>

	<cfset axServices = XmlSearch(Variables.xLCaseComponents,"//component[@path='#LCase(Arguments.Path)#']")>
	<cfif ArrayLen(axServices) EQ 1>
		<cfreturn true>
	</cfif>

	<cfreturn False>
</cffunction>

<cffunction name="hasSpecialService" access="public" returntype="any" output="no">
	<cfargument name="type" type="string" required="true">

	<cfreturn Len(getSpecialServiceName(arguments.type))>
</cffunction>

<cffunction name="isServiceLoaded" access="public" returntype="boolean" output="no" hint="I indicate if the given service is already loaded.">
	<cfargument name="ServiceName" type="string" required="no">

	<cfreturn hasServiceLoaded(Arguments.ServiceName)>
</cffunction>

<cffunction name="loadConfig" access="public" returntype="any" output="no" hint="I load the configuration arguments that will be used as data for the components.">
	<cfargument name="Config" type="any" required="yes">

	<cfset var key = "">

	<cfif isObject(Arguments.Config)>
		<cfif StructKeyExists(Arguments.Config,"dump") AND StructKeyExists(Arguments.Config,"getsetting")>
			<cfset Variables.oConfig = Arguments.Config>
			<cfset This["Config"] = Variables.oConfig>
			<cfif StructCount(Variables.sConfig)>
				<cfloop item="key" collection="#Variables.sConfig#">
					<cfset Variables.oConfig.paramSetting(key,Variables.sConfig[key])>
				</cfloop>
			</cfif>
			<cfset StructAppend(Variables.sConfig,Variables.oConfig.dump(),true)>
		<cfelse>
		</cfif>
	<cfelseif StructKeyExists(Arguments,"Config")>
		<cfset StructAppend(Variables.sConfig,Arguments.Config,true)>
	</cfif>

</cffunction>

<cffunction name="refreshService" access="public" returntype="any" output="no" hint="I refresh the given service component.">
	<cfargument name="ServiceName" type="string" required="no">

	<cfset var dependants = "">
	<cfset var comp = "">

	<!--- Remove the service --->
	<cfset removeService(Arguments.ServiceName)>

	<!--- Refresh missing services --->
	<cfif NOT StructKeyExists(Variables.cache,Arguments.ServiceName)>
		<cfset getService(Arguments.ServiceName)>

		<cfset dependants = getDependants(Arguments.ServiceName)>

		<cfloop index="comp" list="#dependants#">
			<cfset getService(comp)>
		</cfloop>
	</cfif>

	<cfreturn Variables.cache>
</cffunction>

<cffunction name="refreshServices" access="public" returntype="any" output="no" hint="I refresh the given services.">
	<cfargument name="Services" type="string" required="no">

	<cfset removeServices(Arguments.Services)>

	<cfset getAllServices()>

	<cfreturn Variables.cache>
</cffunction>

<cffunction name="refreshStaleServices" access="public" returntype="struct" output="no" hint="I refresh all stale services (those )for which the files have changed since they were instantiated).">

	<cfset var StaleServices = StructKeyList(getStaleServices())>
	<cfset var comp = "">
	<cfset var dependants = "">
	<cfset var dep = "">

	<cfloop list="#StaleServices#" index="comp">
		<cfset refreshService(comp)>
		<cfset dependants = getDependants(comp)>

		<cfloop index="dep" list="#dependants#">
			<cfset refreshService(dep)>
		</cfloop>
	</cfloop>

	<cfreturn Variables.cache>
</cffunction>

<cffunction name="registerServices" access="public" returntype="any" output="no" hint="I register new services.">
	<cfargument name="Components" type="string" required="no">
	<cfargument name="overwrite" type="boolean" default="false">

	<cfset var xSys = variables.xComponents>
	<cfset var ComponentsXml = ToString(variables.xComponents)>
	<cfset var MyComponentXML = "">
	<cfset var xComponent = XmlParse(Trim(arguments.Components))>
	<cfset var xNewComponents = XmlSearch(xComponent,"//component")>
	<cfset var RootPath = "">
	<cfset var dirdelim = CreateObject("java", "java.io.File").separator>

	<cfset var jj = 0>
	<cfset var ii = 0>
	<cfset var kk = 0>
	<cfset var exists = false>
	<cfset var isUpdated = false>

	<cfset var writeComp = arguments.overwrite>

	<cfif StructKeyExists(variables.sConfig,"RootPath") AND Len(Trim(variables.sConfig.RootPath))>
		<cfset RootPath = getConfig("RootPath")>
	<cfelse>
		<cfset RootPath = ExpandPath("/")>
	</cfif>

	<cfloop index="jj" from="1" to="#ArrayLen(xNewComponents)#" step="1">
		<cfset xComponent = xNewComponents[jj]>
		<cfset MyComponentXML = XmlHumanReadable(xComponent,variables.attorder)>

		<cfset exists = false>

		<!--- Check to see if this component already exists --->
		<cfif StructKeyExists(xSys.site.components,"XmlChildren") AND ArrayLen(xSys.site.components.XmlChildren)>
			<cfloop index="ii" from="1" to="#ArrayLen(xSys.site.components.XmlChildren)#" step="1">
				<cfset writeComp = arguments.overwrite>
				<cfif StructKeyExists(xSys.site.components.XmlChildren[ii].XmlAttributes,"name")>
					<cfif xSys.site.components.XmlChildren[ii].XmlAttributes.name eq xComponent.XmlAttributes.name>
						<cfif xSys.site.components.XmlChildren[ii].XmlAttributes.path eq xComponent.XmlAttributes.path>
							<cfset exists = true>
						<cfelse>
							<cfif arguments.overwrite>
								<cfset xSys.site.components.XmlChildren[ii].XmlAttributes.path = xComponent.XmlAttributes.path>
								<cfset isUpdated = true>
								<cfset exists = true>
							<cfelseif
									FileExists( ListAppend(RootPath,ListChangeDelims(xComponent.XmlAttributes.path,dirdelim,'.'),dirdelim)  & ".cfc" )
								AND	NOT FileExists( ListAppend(RootPath,ListChangeDelims(xSys.site.components.XmlChildren[ii].XmlAttributes.path,dirdelim,'.'),dirdelim) & ".cfc" )
							>
								<cfset xSys.site.components.XmlChildren[ii].XmlAttributes.path = xComponent.XmlAttributes.path>
								<cfset isUpdated = true>
								<cfset exists = true>
								<cfset writeComp = true>
							<cfelse>
								<cfthrow message="Another component of the same name (#xComponent.XmlAttributes.name#) already exists (existing path: #xSys.site.components.XmlChildren[ii].XmlAttributes.path#; new path: #xComponent.XmlAttributes.path#).">
							</cfif>
						</cfif>
						<cfif writeComp>
							<!--- <cfset xSys.site.components.XmlChildren[ii].XmlChildren = xComponent.XmlChildren> --->
							<cfset xSys.site.components.XmlChildren[ii].XmlChildren = ArrayNew(1)>
							<cfscript>
							while ( ArrayLen(xSys.site.components.XmlChildren[ii].XmlChildren) ) {
								ArrayDeleteAt(xSys.site.components.XmlChildren[ii].XmlChildren,1);
							}
							</cfscript>
							<cfloop index="kk" from="1" to="#ArrayLen(xComponent.XmlChildren)#" step="1">
								<cfset xSys.site.components.XmlChildren[ii].XmlChildren[ArrayLen(xSys.site.components.XmlChildren[ii].XmlChildren)+1] = XMLElemNew(xSys,"","argument")>
								<cfset xSys.site.components.XmlChildren[ii].XmlChildren[ArrayLen(xSys.site.components.XmlChildren[ii].XmlChildren)].XmlAttributes = xComponent.XmlChildren[kk].XmlAttributes>
							</cfloop>
							<cfset isUpdated = true>
							<cfset variables.xComponents = xSys>
						</cfif>
					</cfif>
				</cfif>
			</cfloop>
		</cfif>

		<!--- If component doesn't exist, add it --->
		<cfif NOT exists>
			<!--- %%Need to check for existence of argument variables --->

			<cfset ComponentsXml = ReplaceNoCase(ComponentsXml, "</components>", "#MyComponentXML#</components>")>
			<cfset xSys = XmlParse(ComponentsXml)>
			<cfset variables.xComponents = xSys>
			<cfset isUpdated = true>
		</cfif>

	</cfloop>

	<cfif isUpdated AND StructKeyExists(Variables,"ComponentsPath") AND FileExists(Variables.ComponentsPath)>
		<cffile action="write" file="#Variables.ComponentsPath#" output="#XmlHumanReadable(ComponentsXml)#">
	</cfif>

	<cfset loadXml(ComponentsXml)>
	<cfset getAllServices()>

</cffunction>

<cffunction name="removeService" access="public" returntype="any" output="no" hint="I remove the given service component from the internal cache.">
	<cfargument name="ServiceName" type="string" required="no">

	<cfset var dependants = "">
	<cfset var comp = "">

	<!--- Remove the service --->
	<cfif StructKeyExists(Variables.cache,Arguments.ServiceName)>
		<cfset StructDelete(Variables.cache,Arguments.ServiceName)>
		<cfset StructDelete(This,Arguments.ServiceName)>
		<cfset StructDelete(Variables.sScope,Arguments.ServiceName)>
		<cfset StructDelete(Variables.metadata,Arguments.ServiceName)>

		<!--- Only go down the rabbit whole if this hasn't been removed already to avoid infinite looping --->

		<cfset dependants = getDependants(Arguments.ServiceName)>

		<cfloop index="comp" list="#dependants#">
			<cfset removeService(comp)>
		</cfloop>
	</cfif>

	<cfset StructClear(Variables.sInternalCache)>

</cffunction>

<cffunction name="removeServices" access="public" returntype="any" output="no" hint="I remove the given service components from the internal cache.">
	<cfargument name="Services" type="string" required="no">

	<cfset var comp = "">

	<!--- True removes all services, otherwise remove each from the list. --->
	<cfif Arguments.Services EQ True>
		<cfif StructCount(Variables.sScope)>
			<cfloop item="comp" collection="#Variables.cache#">
				<cfset StructDelete(Variables.sScope,comp)>
			</cfloop>
		</cfif>
		<cfset StructClear(Variables.cache)>
		<cfset StructClear(Variables.metadata)>
	<cfelseif Len(Arguments.Services)>
		<cfloop index="comp" list="#Arguments.Services#">
			<cfset removeService(comp)>
		</cfloop>
	</cfif>

	<cfset StructClear(Variables.sInternalCache)>

	<cfreturn Variables.cache>
</cffunction>

<cffunction name="setArgs" access="public" returntype="any" output="no" hint="I load the configuration arguments that will be used as data for the components.">

	<cfset loadConfig(Arguments)>

</cffunction>

<cffunction name="setScope" access="public" returntype="any" output="no" hint="I set a scope to which all service references should be copied.">
	<cfargument name="Scope" type="struct" required="yes">

	<cfset var key = "">

	<cfset Variables.sScope = Arguments.Scope>

	<cfloop item="key" collection="#Variables.sScope#">
		<cfif hasService(key) AND NOT hasServiceLoaded(key)>
			<cfset storeServiceReference(key,Variables.sScope[key])>
		</cfif>
	</cfloop>

	<cfloop item="key" collection="#Variables.cache#">
		<cfif NOT StructKeyExists(Variables.sScope,key)>
			<cfset Variables.sScope[key] = Variables.cache[key]>
		</cfif>
	</cfloop>

	<cfset StructClear(Variables.sInternalCache)>

</cffunction>

<cfscript>
/**
* I get a list of services that directly depend on the given service.
*/
public string function getDependants(
	required string ServiceName,
	boolean recurse="false",
	string listed=""
) {
	var axDependants = 0;
	var ii = 0;
	var service = 0;
	var comp = 0;
	var result = Arguments.listed;

	for ( service in ListToArray(Arguments.ServiceName) ) {
		// Find services dependent on this service with component attribute
		axDependants = XmlSearch(Variables.xLCaseComponents,"//component[@name][argument[@component='#LCase(service)#']]");

		for ( ii=1; ii LTE ArrayLen(axDependants); ii++ ) {
			comp = axDependants[ii].XmlAttributes["name"];
			if ( NOT ListFindNoCase(result,comp) ) {
				result = ListAppend(result,comp);
				if ( Arguments.recurse ) {
					result = getDependants(comp,true,result);
				}
			}
		}

		// Find services dependent on this service with name attribute only
		axDependants = XmlSearch(Variables.xLCaseComponents,"//component[@name][argument[@name='#LCase(service)#']]");

		for ( ii=1; ii LTE ArrayLen(axDependants); ii++ ) {
			if (
				NOT (
							StructKeyExists(axDependants[ii].XmlAttributes,"component")
						OR	StructKeyExists(axDependants[ii].XmlAttributes,"value")
						OR	StructKeyExists(axDependants[ii].XmlAttributes,"config")
						OR	StructKeyExists(axDependants[ii].XmlAttributes,"arg")
				)
			) {
				comp = axDependants[ii].XmlAttributes["name"];
				if ( NOT ListFindNoCase(result,comp) ) {
					result = ListAppend(result,comp);
					if ( Arguments.recurse ) {
						result = getDependants(comp,true,result);
					}
				}
			}
		}

	}

	return result;
}

/**
* I get a list of services upon which the given service directly depends
*/
public string function getDependencies(
	required string ServiceName,
	boolean recurse="false",
	string listed=""
) {
	var axServices = XmlSearch(Variables.xLCaseComponents,"//component[@name='#LCase(Arguments.ServiceName)#']/argument[@component]");
	var xService = 0;
	var result = "";

	for ( xService in axServices ) {
		if ( hasService(xService.XmlAttributes["component"]) ) {
			result = ListAppend(
				result,
				xService.XmlAttributes["component"]
			);
		}
	}

	return result;
}

/**
* I get a list of services that directly depend on the given service.
*/
public struct function getDependenciesStruct(
	required string ServiceName,
	string listed=""
) {
	var sResult = {};
	var dependencies = getDependencies(ServiceName=Arguments.ServiceName);
	var name = "";

	Arguments.listed = ListAppend(Arguments.listed,Arguments.ServiceName);

	for ( name in ListToArray(dependencies) ) {
		if ( ListFindNoCase(Arguments.listed,name) ) {
			if ( ListFirst(Arguments.listed) EQ name ) {
				sResult[name] = "PARENT";
			} else {
				sResult[name] = "REPEAT";
			}
		} else {
			sResult[name] = getDependenciesStruct(name,Arguments.listed);
			//sResult[name] = getDependants(name);
			Arguments.listed = ListAppend(Arguments.listed,name);
			Arguments.listed = ListAppend(Arguments.listed,StructKeyList(sResult[name])	);
		}
	}

	//Arguments.listed = ListAppend(Arguments.listed,dependencies);

	return sResult;
}

/**
* I get a list of services that directly depend on the given service.
*/
public struct function getDependencyCircles(
	required string ServiceName
) {
	var sDependants = getDependenciesStruct(Arguments.ServiceName);

	return removeRegKeys(sDependants);
}
	private struct function removeRegKeys(required struct struct) {
		var key = "";

		for ( key in Arguments.struct ) {
			if ( isSimpleValue(Arguments.struct[key]) ) {
				if ( Arguments.struct[key] NEQ "PARENT" ) {
					StructDelete(Arguments.struct,key);
				}
			} else if ( isStruct(Arguments.struct[key]) ) {
				if ( StructCount(Arguments.struct[key]) ) {
					Arguments.struct[key] = removeRegKeys(Arguments.struct[key]);
				}
				if ( NOT StructCount(Arguments.struct[key]) ) {
					StructDelete(Arguments.struct,key);
				}
			}
		}

		return Arguments.struct;
	}

/**
* I return the prefix for locks on this instance.
*/
private string function getLockNamePrefix() {
	var result = "ServiceFactory";
	var ext = "";

	try {
		ext = Application.applicationname;
	} catch ( any e ) {
		//ext = Variables.UUID;
	}
	
	result &= "_#ext#";

	return result;
}

private function initService(
	required string ServiceName,
	struct sArgs
) {
	var oService = 0;

	lock name="#getLockNamePrefix()#:Init:#Arguments.ServiceName#" timeout="30" throwontimeout="true" {
		oService = Variables.cache[Arguments.ServiceName].init(ArgumentCollection=sArgs);
	}

	return oService;
}

/**
* I put a reference to ServiceFactory as a servicee within Service Factory.
*/
private function loadServiceFactory() {
	
	// Ability to pass ServiceFactory into other components (not recommended)
	if ( NOT StructKeyExists(Variables.cache,"ServiceFactory") ) {
		Variables.cache["ServiceFactory"] = This;
		Variables.sScope["ServiceFactory"] = This;
	}
	if ( NOT StructKeyExists(Variables.metadata,"ServiceFactory") ) {
		Variables.metadata["ServiceFactory"] = getMetaData(variables.cache["ServiceFactory"]);
		Variables.metadata["ServiceFactory"]["DateLoaded"] = now();
		Variables.metadata["ServiceFactory"]["LoadTime"] = Variables.LoadTime;
	}

}

/**
* I make init arguments for a component. Return true/false on whether we should load this component.
*/
private boolean function makeInitArg(
	string ServiceName,
	required struct sArgs,
	required sAttribs
) {
	var result = true;
	var str = "";

	if ( StructKeyExists(Arguments.sAttribs,"component") ) {
		str = 'component="#sAttribs.component#"';
		if ( hasService(Arguments.sAttribs["component"]) ) {
			Arguments.sArgs[Arguments.sAttribs["name"]] = getService(Arguments.sAttribs["component"]);
		}
	} else if ( StructKeyExists(Arguments.sAttribs,"arg") ) {
		str = 'arg="#sAttribs.arg#"';
		if ( hasConfig(Arguments.sAttribs["arg"]) ) {
			Arguments.sArgs[Arguments.sAttribs["name"]] = getConfig(Arguments.sAttribs["arg"]);
		}
	} else if ( StructKeyExists(Arguments.sAttribs,"config") ) {
		str = 'config="#Arguments.sAttribs.config#"';
		if ( hasConfig(Arguments.sAttribs["config"]) ) {
			Arguments.sArgs[Arguments.sAttribs["name"]] = getConfig(Arguments.sAttribs["config"]);
		}
	} else if ( StructKeyExists(Arguments.sAttribs,"value") ) {
		str = 'value="#sAttribs.value#"';
		Arguments.sArgs[Arguments.sAttribs["name"]] = Arguments.sAttribs["value"];
	} else {
		str = 'name="#Arguments.sAttribs.name#"';
		if ( hasService(Arguments.sAttribs["name"]) ) {
			Arguments.sArgs[Arguments.sAttribs["name"]] = getService(Arguments.sAttribs["name"]);
		} else if ( hasConfig(Arguments.sAttribs["name"]) ) {
			Arguments.sArgs[Arguments.sAttribs["name"]] = getConfig(Arguments.sAttribs["name"]);
		}
	}
	if ( NOT StructKeyExists(Arguments.sArgs,Arguments.sAttribs["name"]) ) {
		if ( StructKeyExists(Arguments.sAttribs,"ifmissing") ) {
			if ( Arguments.sAttribs.ifmissing EQ "skiparg" ) {
				// Do nothing, just skip the argument
			} else if ( sAttribs.ifmissing EQ "skipcomp" ) {
				result = false;
			} else {
				throwError("The service #Arguments.ServiceName# requires the argument #Arguments.sAttribs.name#, the value for which (#str#) is not available.");
			}
		} else {
			throwError("The service #Arguments.ServiceName# requires the argument #Arguments.sAttribs.name#, the value for which (#str#) is not available.");
		}
	}

	return result;
}

private function storeServiceReference(
	string ServiceName,
	oService
) {

	lock name="#getLockNamePrefix()#:storeServiceReference:#ServiceName#" timeout="15" {
		/// Store reference to service in needed spaces
		Variables.cache[Arguments.ServiceName] = oService;
		This[Arguments.ServiceName] = oService;
		Variables.sScope[Arguments.ServiceName] = oService;

		// Store metadata about service (include when it was loaded and how long it took to initialize)
		Variables.metadata[Arguments.ServiceName] = StructCopy(getMetaData(oService));
	}
}

private void function throwError(
	required string message,
	string errorcode="",
	string detail="",
	string extendedinfo=""
) {
	throw(
		message="#arguments.message#",
		errorcode="#arguments.errorcode#",
		detail="#arguments.detail#",
		type="ServiceFactory",
		extendedinfo="#arguments.extendedinfo#"
	);
}

/**
 * Formats an XML document for readability.
 * update by Fabio Serra to CR code
 * update by Steve Bryant to attribute ordering
 *
 * @param XmlDoc 	 XML document. (Required)
 * @return Returns a string.
 * @author Steve Bryant (steve@bryantwebconsulting.com)
 * @version 2, March 20, 2006
 * @version 3, March 07, 2010
 */
function XmlHumanReadable(XmlDoc) {
	var elem = "";
	var result = "";
	var tab = "	";
	var att = "";
	var ii = 0;
	var temp = "";
	var cr = createObject("java","java.lang.System").getProperty("line.separator");
	var attorder = "";

	if ( ArrayLen(arguments) GT 1 AND isSimpleValue(arguments[2]) ) {
		attorder = arguments[2];
	}

	if ( isSimpleValue(XmlDoc) ) {
		XmlDoc = XmlParse(XmlDoc);
	}

	if ( isXmlDoc(XmlDoc) ) {
		elem = XmlDoc.XmlRoot;//If this is an XML Document, use the root element
	} else if ( IsXmlElem(XmlDoc) ) {
		elem = XmlDoc;//If this is an XML Document, use it as-as
	} else if ( NOT isXmlDoc(XmlDoc) ) {
		XmlDoc = XmlParse(XmlDoc);//Otherwise, try to parse it as an XML string
		elem = XmlDoc.XmlRoot;//Then use the root of the resulting document
	}
	//Now we are just working with an XML element
	result = "<#elem.XmlName#";//start with the element name
	if ( StructKeyExists(elem,"XmlAttributes") ) {//Add any attributes
		for ( ii=1; ii LTE ListLen(attorder); ii=ii+1 ) {
			att = ListGetAt(attorder,ii);
			if ( StructKeyExists(elem.XmlAttributes,att) AND NOT ( att EQ "xmlns" AND elem.XmlAttributes[att] EQ "" ) ) {
				result = '#result# #att#="#XmlFormat(elem.XmlAttributes[att])#"';
			}
		}
		for ( att in elem.XmlAttributes ) {
			if ( NOT ( att EQ "xmlns" AND elem.XmlAttributes[att] EQ "" ) AND NOT ListFindNoCase(attorder,att) ) {
				result = '#result# #att#="#XmlFormat(elem.XmlAttributes[att])#"';
			}
		}
	}
	if ( Len(elem.XmlText) OR (StructKeyExists(elem,"XmlChildren") AND ArrayLen(elem.XmlChildren)) ) {
		result = "#result#>#cr#";//Add a carriage return for text/nested elements
		if ( Len(Trim(elem.XmlText)) ) {//Add any text in this element
			result = "#result##tab##XmlFormat(Trim(elem.XmlText))##cr#";
		}
		if ( StructKeyExists(elem,"XmlChildren") AND ArrayLen(elem.XmlChildren) ) {
			for ( ii=1; ii lte ArrayLen(elem.XmlChildren); ii=ii+1 ) {
				temp = Trim(XmlHumanReadable(elem.XmlChildren[ii],attorder));
				temp = "#tab##ReplaceNoCase(trim(temp), cr, "#cr##tab#", "ALL")#";//indent
				result = "#result##temp##cr#";
			}//Add each nested-element (indented) by using recursive call
		}
		result = "#result#</#elem.XmlName#>";//Close element
	} else {
		result = "#result# />";//self-close if the element doesn't contain anything
	}

	return result;
}
</cfscript>
</cfcomponent>

window.addEventListener("DOMContentLoaded", () => {

	let cancelButtons = document.querySelectorAll('input[type="button"].cancel,input[type="button"][value="Cancel"].submit-cancel,input[type="button"][value="Cancel"].Submit-Cancel-Delete');
	if (NodeList.prototype.isPrototypeOf(cancelButtons)) {
		cancelButtons.forEach(button => {
			button.addEventListener('click', (event) => {
				let b = event.target;
				if (b.dataset && b.dataset.cancelurl) {
					let cancelURL = b.dataset.cancelurl;
					location.replace(cancelURL);
				} else {
					history.back();
				}
			});
		});
	}

	let confirmInputs = document.querySelectorAll(".sebform input[data-confirmmsg]");
	if (NodeList.prototype.isPrototypeOf(confirmInputs)) {
		confirmInputs.forEach(confirmer => {
			confirmer.addEventListener('click', (e) => {
				const msg = e.target.dataset.confirmmsg;
				if (!confirm(msg)) {
					e.preventDefault()
				} else {
					return true;
				}
			});
		});
	}

	let maxLenCounters = document.querySelectorAll(".sebTextareaMaxLength");
	if (NodeList.prototype.isPrototypeOf(maxLenCounters)) {
		maxLenCounters.forEach(counter => {
			const textarea = counter.previousElementSibling;
			const maxlen = parseInt(counter.getAttribute('data-maxlen'));
			const span = counter.lastElementChild;
			// Set the chars remaining in case the user reloaded the page and sebField has the wrong conut from the db
			const currentCharCount = textarea.value.length;
			const remainingCount = maxlen - currentCharCount;
			span.textContent = remainingCount;
			// Now add a listener to update the count as the user types
			textarea.addEventListener("keyup", (event) => {
				const currentCharCount = event.target.value.length;
				const remainingCount = maxlen - currentCharCount;
				span.textContent = remainingCount;
			  });
		});
	}

	let otherInputs = document.querySelectorAll(".input-other");
	if (NodeList.prototype.isPrototypeOf(otherInputs)) {
		otherInputs.forEach(input => {
			input.addEventListener('click', (e) => {
				let b = e.target;
				let parentID = b.dataset.parentid;
				document.getElementById(parentID).checked = true;
			});
		});
	}

});

function sebForm() {

	if (typeof qFormAPI !== 'undefined') {
		librarypath = typeof(librarypath) != 'undefined' ? librarypath : 42;

		qFormAPI.setLibraryPath(librarypath);
		qFormAPI.include("*");
		qFormAPI.librarypath = librarypath;
	}

}

sebForm.prototype.addEvent = function(obj, evType, fn) {
	if (obj.addEventListener){
		obj.addEventListener(evType, fn, true);
		return true;
	} else if (obj.attachEvent){
		var r = obj.attachEvent("on"+evType, fn);
		return r;
	} else {
		return false;
	}
}
sebForm.prototype.addEventToId = function(id, evType, fn) {
	addEvent(document.getElementById(id), evType, fn);
}
sebForm.prototype.setStyleById = function(i, p, v) {
	var n = document.getElementById(i);
	n.style[p] = v;
}

//A generic show/hide function that can be effectively extended by other functions
sebForm.prototype.toggleField = function(field,action) {
	if ( !document.getElementById ) {return false;}
	if ( !document.getElementById('lbl-' + field) ) {return false;}
	
	var lblOptions = document.getElementById('lbl-' + field);
	var inpOptions;
	var oOptions;
	var dispType;
	
	if ( document.getElementById(field + '_set') ) {
		inpOptions = document.getElementById(field + '_set');
	} else {
		inpOptions = document.getElementById(field);
	}
	
	if ( lblOptions.parentNode.nodeName == "DIV" ) {
		oOptions = lblOptions.parentNode;
		dispType = 'block';
	} else if ( lblOptions.parentNode.parentNode.nodeName == "DIV" ) {
		oOptions = lblOptions.parentNode.parentNode;
		dispType = 'block';
	} else if ( lblOptions.parentNode.parentNode.nodeName == "TR" ) {
		oOptions = lblOptions.parentNode.parentNode;
		dispType = 'table-row';
	}
	
	if ( action == 'hide' ) {
		oOptions.style.display = "none";
		lblOptions.style.display = "none";
		inpOptions.style.display = "none";
	} else {
		try {
			oOptions.style.display = dispType;
		} catch (err) {
			oOptions.style.display = "block";
		}
		lblOptions.style.display = "block";
		inpOptions.style.display = "block";
	}
}
sebForm.prototype.showOptions = function(type) {
	var sebform = this;
	if (!document.getElementById) {return false;}
	if ( arguments.length >= 2 ) {
		field = arguments[1];
	} else {
		field = arguments[0];
	}
	var allOptions = document.getElementById('all' + type + '_1');
	
	if ( allOptions.checked ) {
		sebform.toggleField(field,'hide')
	} else {
		sebform.toggleField(field,'show')
	}
}
sebForm.prototype.getRequiredFields = function(fields){
	var aFields = fields.split(',');
	var ii = 0;
	var aResult = new Array();
	
	for ( ii in aFields ) {
		if ( sebForm.isFieldRequired(aFields[ii]) ) {
			aResult[aResult.length] = aFields[ii];
		}
	}
	
	return aResult;
}
sebForm.isFieldRequired = function(fieldName) {
	var field = document.querySelector('[name="' + fieldName + '"]');

	return ( field && field.hasAttribute("required") );
}
sebForm.prototype.loadFKGroup = function(fkid,groupid,fields) {
	var oField = document.getElementById(fkid);
	var optiontext = '(New ' + oField.title + ')';
	var sebform = this;
	var aReqFields = sebform.getRequiredFields(fields);
	var isFKRequired = false;

	if ( sebForm.isFieldRequired(fkid) ) { isFKRequired = true }
	
	var chooseField = function() {
		var ii = 0;
		var isRequired;
		if ( oField.options[oField.selectedIndex].text == optiontext ) {
			sebform.setStyleById(groupid,'display','block');
			isRequired = true;
			sebForm.setRequired(fkid,false);
		} else {
			sebform.setStyleById(groupid,'display','none');
			isRequired = false;
			sebForm.setRequired(fkid,isFKRequired);
		}
		for ( ii in aReqFields ) {
			sebForm.setRequired(aReqFields[ii],isRequired);
		}
	}
	
	
	chooseField();
	sebform.addEvent(oField,'change',chooseField);
	oField.options[oField.options.length] = new Option(optiontext,'');
}

sebForm.prototype.setFKGroup = function(fkid, groupid, fields){
	var sebform = this;
	sebform.addEvent(window,'load',function(){sebform.loadFKGroup(fkid,groupid,fields)});
}

sebForm.setRequired = function(fieldName,isRequired) {
	var field = document.querySelector('[name="' + fieldName + '"]');

	if ( isRequired == true ) {
		field.setAttribute("required", "true");
	} else {
		field.removeAttribute("required");
	}
}
window.addEventListener("DOMContentLoaded", () => {
	let confirmInputs = document.querySelectorAll(".submit-confirm");
	if (NodeList.prototype.isPrototypeOf(confirmInputs)) {
		confirmInputs.forEach(input => {
			input.addEventListener('click', (e) => {
				const msg = e.target.dataset.confirmmsg;
				if (!confirm(msg)) {
					e.preventDefault()
				} else {
					return true;
				}
			});
		});
	}

	let tdEditIts = document.querySelectorAll("td.editit");
	if (NodeList.prototype.isPrototypeOf(tdEditIts)) {
		tdEditIts.forEach(td => {
			var descendants = td.querySelectorAll("*");
			td.addEventListener('click', (e) => {
				let t = e.target;
				if (t.tagName.toLowerCase() == 'td') {
					let editPage = t.dataset.editpage;
					let pkid = t.dataset.pkid;
					sebEditIt(editPage, pkid);
				}
			});
			// The td could have any kind of html in it so we have to listen to descendants
			if (NodeList.prototype.isPrototypeOf(descendants)) {
				descendants.forEach(descendant => {
					descendant.addEventListener('click', (e) => {
						let t = e.target;
						let tdAncestor = t.closest('td');
						if (tdAncestor.tagName.toLowerCase() == 'td') {
							let editPage = tdAncestor.dataset.editpage;
							let pkid = tdAncestor.dataset.pkid;
							sebEditIt(editPage, pkid);
						}
					});
				});
			}
		});
	}
});
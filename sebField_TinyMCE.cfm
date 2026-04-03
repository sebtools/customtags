<cfsavecontent variable="input"><cfoutput>
	<script src="#ParentAtts.librarypath#tinymce/tinymce.min.js" referrerpolicy="origin"></script>
	<cf_serve file="#ParentAtts.librarypath#tinymce_config.js" action="inline">
	<textarea class="tinymce" name="#attributes.fieldname#">#attributes.value#</textarea>
</cfoutput></cfsavecontent>
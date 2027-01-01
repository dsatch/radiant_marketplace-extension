module RadiantMarketplace
  # What this adds to the page editor's "Add from the site" menu, if the CKEditor
  # extension is installed. The words are in the locale file, under site_forms.
  module EditorForms
    def self.add(editor = defined?(::RadiantCkEditorFilter) && ::RadiantCkEditorFilter)
      return unless editor.respond_to?(:form)

      editor.form "marketplace", needs: "adverts", block: true,
        fields: { what: { type: :choice, options: { adverts: "<r:adverts />", mine: "<r:my_adverts />", new: "<r:new_advert />",
                                                    company: "<r:edit_company_listing />" } } },
        code: "%{what}"
    end
  end
end

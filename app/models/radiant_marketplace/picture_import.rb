module RadiantMarketplace
  # Brings an old site's advert pictures into Active Storage, from its
  # public/attachments/images folder (12/original/slabs.jpg). The adverts
  # come with the site's database. The old files are only read, and an
  # advert that already has its picture is left alone, so it can be run
  # again.
  class PictureImport
    Result = Struct.new(:imported, :already, :missing)

    def initialize(folder) = @folder = Pathname.new(folder)

    def run
      result = Result.new([], 0, [])
      Advert.with_attached_picture.where.not(image_file_name: [nil, ""]).find_each do |advert|
        next result.already += 1 if advert.picture.attached?

        path = @folder.join(advert.id.to_s, "original", File.basename(advert.image_file_name))
        next result.missing << advert unless path.file?

        bring_in(advert, path)
        result.imported << advert
      end
      result
    end

    private

    # Without touching the advert, whose date decides its place in the list.
    def bring_in(advert, path)
      type = Marcel::MimeType.for(path, name: advert.image_file_name)
      File.open(path, "rb") do |io|
        blob = ActiveStorage::Blob.create_and_upload!(io:, filename: advert.image_file_name, content_type: type, identify: false,
                                                      metadata: { identified: true, analyzed: true })
        ActiveStorage::Attachment.insert({ name: "picture", record_type: Advert.polymorphic_name, record_id: advert.id,
                                           blob_id: blob.id, created_at: Time.current })
      end
      advert.update_columns(image_content_type: type)
    end
  end
end

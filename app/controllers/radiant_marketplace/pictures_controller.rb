module RadiantMarketplace
  # Adverts' pictures, at their old addresses, such as
  # /attachments/images/12/medium/slabs.jpg, for anyone, as before.
  class PicturesController < ActionController::Base
    BUSY = [ActiveRecord::QueryAborted, ActiveRecord::TransactionRollbackError].freeze

    def show
      advert = Advert.find_by(id: params[:id], image_file_name: params[:filename])
      blob = advert && patiently { advert.blob_at(params[:size]) }
      return head(:not_found) unless blob

      # A replaced picture can have the same address, so browsers check.
      expires_in 5.minutes, public: true
      send_blob(blob) if stale?(strong_etag: blob.checksum, public: true)
    rescue Vips::Error, ActiveStorage::Error => e
      logger.warn "Advert #{params[:id]}'s picture couldn't be shown: #{e.message}"
      expires_now
      head :not_found
    end

    private

    # A page of new thumbnails is made all at once, which can keep the
    # database too busy to record them (SQLite above all).
    def patiently
      tries ||= 0
      yield
    rescue *BUSY
      raise if (tries += 1) > 10

      sleep(rand(0.05..0.3))
      retry
    end

    # Only pictures show in the browser; any other type is downloaded.
    def send_blob(blob)
      picture = Advert::PICTURES.include?(blob.content_type)
      send_data blob.download, filename: blob.filename.sanitized, disposition: picture ? "inline" : "attachment",
                               type: picture ? blob.content_type : "application/octet-stream"
    end
  end
end

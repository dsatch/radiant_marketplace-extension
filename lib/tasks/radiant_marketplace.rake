namespace :radiant_marketplace do
  desc "Email the owners of adverts that expire in a week (run it once a day)"
  task email_warnings: :environment do
    RadiantMarketplace::ExpiryReminders.send_all do |advert, error|
      if error then puts "Advert #{advert.id} couldn't be emailed about: #{error.message}"
      else puts "Emailed #{advert.reader.email}; advert #{advert.id} expires on #{advert.expires_on}."
      end
    end
  rescue RadiantMarketplace::ExpiryReminders::NotSetUp => e
    abort e.message
  end

  desc "Bring in the old site's advert pictures: rake 'radiant_marketplace:import_pictures[/path/to/old/public/attachments/images]'"
  task :import_pictures, [:folder] => :environment do |_task, args|
    abort "Give the old site's public/attachments/images folder." if args[:folder].blank?
    abort "There's no folder #{args[:folder]}." unless File.directory?(args[:folder])

    result = RadiantMarketplace::PictureImport.new(args[:folder]).run
    puts "#{result.imported.size} pictures brought in, #{result.already} already here, #{result.missing.size} missing."
    result.missing.each { |advert| puts "Missing: advert #{advert.id}, #{advert.image_file_name}" }
  end
end

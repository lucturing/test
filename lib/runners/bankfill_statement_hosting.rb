Account.miser.map do |account|
  account.statements.map do |statement|
    next unless statement.url.include?('treasuryprime.com')
    statement.update(original_url: statement.url) unless statement.original_url
    connection =
      Faraday.new(url: statement.url) do |connection|
        connection.adapter Faraday.default_adapter
        connection.basic_auth(
          ENV.fetch('TP_API_KEY'),
          ENV.fetch('TP_API_SECRET')
        )
        connection.options[:open_timeout] = 5
        connection.options[:timeout] = 15
      end

    file_name =
      "#{SecureRandom.hex}-monthly-statement-#{account.tp_id}-#{statement.date.strftime('%m-%Y')}.pdf"
    path = "#{Rails.root}/tmp/#{file_name}"

    response =
      connection.get { |req| req.headers['Content-Type'] = 'application/json' }

    File.open(path, 'wb') { |f| f.write(response.body) }

    SecureFiles::StatementsUploader.new(
      file: File.open(path),
      file_name: file_name
    ).process
    statement.update(url: file_name)
  end
end

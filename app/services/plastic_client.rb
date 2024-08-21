class PlasticClient
  def tokenize(id:)
    response = api.get("/cards/#{id}/tokenize?client_id=#{ENV.fetch('PLASTIC_KEY')}&client_secret=#{ENV.fetch('PLASTIC_SECRET')}")

    OpenStruct.new(JSON.parse(response.body).dig('card'))
  end

  private

  def api
    @api ||=
      Faraday.new(
        url: ENV.fetch('PLASTIC_URL'),
        headers: {
          'x-api-key' => ENV.fetch('TOKEN_ID_KEY'),
          'content-type' => 'application/json'
        }
      ) do |connection|
        connection.request(
          :retry,
          { methods: %i[post], exceptions: [Faraday::TimeoutError] }
        )
      end
  end
end

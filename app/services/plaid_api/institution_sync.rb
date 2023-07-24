module PlaidApi
  class InstitutionSync < Base
    def process
      institutions = []

      count = 500
      index = 0
      response = fetch(count, index)

      while response&.institutions&.count > 0
        response = fetch(count, index)
        response.institutions.map { |data| upsert(data) }
        index += count
      end
    end

    def upsert(data)
      ins = PlaidInstitution.find_by(external_id: data.institution_id)
      attrs = {
        name: data.name,
        primary_color: data.primary_color,
        logo_base64: data.logo
      }
      if ins
        ins.update(attrs)
      else
        PlaidInstitution.create(
          attrs.merge({ external_id: data.institution_id })
        )
      end
    end

    def fetch(count, offset)
      request =
        Plaid::InstitutionsGetRequest.new(
          {
            count: count,
            offset: offset,
            country_codes: ['US'],
            options: {
              include_optional_metadata: true
            }
          }
        )
      response = client.institutions_get(request)
    rescue Faraday::ConnectionFailed, Faraday::SSLError
      OpenStruct.new(institutions: [])
    rescue Plaid::ApiError => e
      OpenStruct.new(institutions: [])
    end
  end
end

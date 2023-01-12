FactoryBot.define do
  factory :box_api_response, class: Vault::Responses::Generic do
    body { {} }
    status { 200 }

    initialize_with do
      new(OpenStruct.new(attributes.merge(body: body.to_json)))
    end
  end
end

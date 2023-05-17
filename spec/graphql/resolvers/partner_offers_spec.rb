require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PartnerOffers do
  let!(:user) { create(:user, :with_partner, :with_account) }
  let!(:offer) { create(:partner_offer) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq PartnerOffer.none
      end
    end

    context 'with an authenticated user' do
      it 'returns accounts a user has' do
        expect(subject.resolve.to_a).to eq [offer]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query partnerOffers {
          partnerOffers {
            id
            body
            ctaCopy
            ctaUrl
            description
            imageUrl
            title
          }
        }
      GRAPHQL

    context 'partnerOffer type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        o = OpenStruct.new(response.data['partnerOffers'][0])
        expect(o.id).to eq offer.id.to_s
        expect(o.body).to eq offer.body
        expect(o.ctaCopy).to eq offer.cta_copy
        expect(o.ctaUrl).to eq offer.cta_url
        expect(o.description).to eq offer.description
        expect(o.imageUrl).to eq offer.image_url
        expect(o.title).to eq offer.title
      end
    end
  end
end

require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreatePartnerOffer do
  let!(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      body: 'My Body',
      title: 'My Title',
      description: 'My description',
      image_url: 'https://myimage.com/image.png',
      cta_copy: 'Click this',
      cta_url: 'https://mylocation.com?zeta=true',
      position: 3
    }
  end

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           partner_offer: nil,
           errors: [
             {
               path: %w[attributes admin],
               message: 'You dont have the right, no no no.'
             }
           ]
         )
    end
  end

  context 'with valid arguments' do
    it 'creates a partner offer with expected params' do
      resp = subject.resolve(**args)
      expect(resp.errors).to eq []
      expect(resp.partner_offer.id).to_not eq nil
      expect(resp.partner_offer.title).to eq args[:title]
      expect(resp.partner_offer.body).to eq args[:body]
      expect(resp.partner_offer.description).to eq args[:description]
      expect(resp.partner_offer.image_url).to eq args[:image_url]
      expect(resp.partner_offer.cta_copy).to eq args[:cta_copy]
      expect(resp.partner_offer.cta_url).to eq args[:cta_url]
      expect(resp.partner_offer.position).to eq args[:position]
    end
  end

  context 'error states' do
    it 'returns an error on an invalid image url' do
      data = args.merge(image_url: 'htp:/baddurl')
      resp = subject.resolve(**data)
      expect(resp.errors).to eq [
           {
             message: 'Must be a valid url that uses https.',
             path: %w[attributes imageUrl]
           }
         ]
    end

    it 'returns an error on an invalid cta url' do
      data = args.merge(cta_url: 'htp:/baddurl')
      resp = subject.resolve(**data)
      expect(resp.errors).to eq [
           {
             message: 'Must be a valid url that uses https.',
             path: %w[attributes ctaUrl]
           }
         ]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminCreatePartnerOffer($input: CreatePartnerOfferInput!) {
          adminCreatePartnerOffer(input: $input) {
            partnerOffer {
              id
              title
              body
              description
              imageUrl
              ctaCopy
              ctaUrl
              position
              active
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'partnerOffer type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: args
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        offer =
          OpenStruct.new(
            response.data['adminCreatePartnerOffer']['partnerOffer']
          )
        expect(offer.id).to_not eq nil
        expect(offer.title).to eq args['title']
        expect(offer.body).to eq args['body']
        expect(offer.description).to eq args['description']
        expect(offer.image_url).to eq args['image_url']
        expect(offer.cta_copy).to eq args['cta_copy']
        expect(offer.cta_url).to eq args['cta_url']
        expect(offer.position).to eq args['position']
      end
    end
  end
end

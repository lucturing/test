require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditPartnerOffer do
  let!(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:offer) do
    create(
      :partner_offer,
      body: 'My body',
      title: 'My Title',
      description: 'My description',
      image_url: 'https://myimage.com/image.png',
      cta_copy: 'Click this',
      cta_url: 'https://mylocation.com?zeta=true',
      position: 1
    )
  end

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(id: offer.id)).to eq OpenStruct.new(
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

  it 'returns an error if the offer cant be found' do
    expect(subject.resolve(id: 1232)).to eq OpenStruct.new(
         partner_offer: nil,
         errors: [
           { path: %w[attributes id], message: 'That offer could not be found' }
         ]
       )
  end

  it 'accepts a title change' do
    expect(offer.title).to_not eq 'My New Title'
    r = subject.resolve(id: offer.id, title: 'My New Title')
    expect(r.errors).to eq []
    expect(r.partner_offer.title).to eq 'My New Title'
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditPartnerOffer($input: EditPartnerOfferInput!) {
          adminEditPartnerOffer(input: $input) {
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
      let(:args) do
        {
          title: 'my new title',
          body: 'my new body',
          description: 'my new description',
          image_url: 'https://image.com',
          cta_url: 'https://image.com',
          cta_copy: 'click this',
          position: 2,
          active: false
        }
      end

      let(:response) do
        mutation(
          query_string,
          variables: {
            input: args.merge(id: offer.id)
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        r_offer =
          OpenStruct.new(response.data['adminEditPartnerOffer']['partnerOffer'])

        expect(r_offer.id).to eq offer.id.to_s
        expect(r_offer.title).to eq 'my new title'
        expect(r_offer.body).to eq 'my new body'
        expect(r_offer.description).to eq 'my new description'
        expect(r_offer.imageUrl).to eq 'https://image.com'
        expect(r_offer.ctaUrl).to eq 'https://image.com'
        expect(r_offer.ctaCopy).to eq 'click this'
        expect(r_offer.position).to eq 2
        expect(r_offer.active).to eq false
      end
    end
  end
end

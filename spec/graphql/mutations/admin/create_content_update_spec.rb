require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateContentUpdate do
  let!(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      app_version: '3.0.3',
      title: 'Whats up!',
      body: 'This is awesome',
      image_url: 'https://www.askzeta.com'
    }
  end

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           content_update: nil,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'with valid arguments' do
    it 'creates a content update with expected params' do
      resp = subject.resolve(**args)
      expect(resp.errors).to eq []
      expect(resp.content_update.id).to_not eq nil
      expect(resp.content_update.title).to eq 'Whats up!'
      expect(resp.content_update.body).to eq 'This is awesome'
      expect(resp.content_update.app_version).to eq 303
      expect(resp.content_update.image_url).to eq 'https://www.askzeta.com'
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminCreateContentUpdate($input: CreateContentUpdateInput!) {
          adminCreateContentUpdate(input: $input) {
            contentUpdate {
              id
              title
              body
              appVersion
              imageUrl
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'adminContentUpdate type' do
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
        expect(response.data['adminCreateContentUpdate']['errors']).to eq []
        expect(
          response.data['adminCreateContentUpdate']['contentUpdate']['id']
        ).to_not eq nil.to_s
        expect(
          response.data['adminCreateContentUpdate']['contentUpdate']['title']
        ).to eq 'Whats up!'
        expect(
          response.data['adminCreateContentUpdate']['contentUpdate']['body']
        ).to eq 'This is awesome'
        expect(
          response.data['adminCreateContentUpdate']['contentUpdate'][
            'appVersion'
          ]
        ).to eq 303
        expect(
          response.data['adminCreateContentUpdate']['contentUpdate']['imageUrl']
        ).to eq 'https://www.askzeta.com'
      end
    end
  end
end

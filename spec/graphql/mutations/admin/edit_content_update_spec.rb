require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditContentUpdate do
  let!(:admin) { create(:admin) }
  let(:cu) do
    create(
      :content_update,
      creator: admin,
      title: 'do not',
      body: 'match',
      image_url: 'http://localhost:3000'
    )
  end
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: cu.id)).to eq OpenStruct.new(
           content_update: nil,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'for a missing content update' do
    it 'returns an error response' do
      expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
           content_update: nil,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end
  end

  context 'with valid arguments' do
    it 'updates the title' do
      resp = subject.resolve(id: cu.id, title: 'Why hello...')
      expect(resp.errors).to eq []
      expect(resp.content_update.id).to eq cu.id
      expect(resp.content_update.title).to eq 'Why hello...'
      expect(resp.content_update.segment).to eq 'unrestricted'
    end

    it 'updates the body' do
      resp = subject.resolve(id: cu.id, body: 'Why hello...')
      expect(resp.errors).to eq []
      expect(resp.content_update.id).to eq cu.id
      expect(resp.content_update.body).to eq 'Why hello...'
      expect(resp.content_update.segment).to eq 'unrestricted'
    end

    it 'updates the app version' do
      resp = subject.resolve(id: cu.id, app_version: '10.0.1')
      expect(resp.errors).to eq []
      expect(resp.content_update.id).to eq cu.id
      expect(resp.content_update.app_version).to eq 1001
      expect(resp.content_update.segment).to eq 'unrestricted'
    end

    it 'updates the image url' do
      resp = subject.resolve(id: cu.id, image_url: 'https://www.askzeta.com')
      expect(resp.errors).to eq []
      expect(resp.content_update.id).to eq cu.id
      expect(resp.content_update.image_url).to eq 'https://www.askzeta.com'
      expect(resp.content_update.segment).to eq 'unrestricted'
    end

    it 'updates the segment' do
      resp = subject.resolve(id: cu.id, segment: 'vip')
      expect(resp.errors).to eq []
      expect(resp.content_update.id).to eq cu.id
      expect(resp.content_update.segment).to eq 'vip'
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditContentUpdate($input: EditContentUpdateInput!) {
          adminEditContentUpdate(input: $input) {
            contentUpdate {
              id
              title
              body
              appVersion
              imageUrl
              segment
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
            input: {
              id: cu.id,
              title: 'today',
              body: 'is the best',
              app_version: '12.3.2',
              image_url: 'https://www2.askzeta.com'
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminEditContentUpdate']['errors']).to eq []
        expect(response.data['adminEditContentUpdate']['contentUpdate']).to eq(
          'id' => cu.id.to_s,
          'title' => 'today',
          'body' => 'is the best',
          'appVersion' => 1232,
          'imageUrl' => 'https://www2.askzeta.com',
          'segment' => 'unrestricted'
        )
      end
    end
  end
end

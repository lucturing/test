require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::ContentUpdates do
  let(:user) { create(:user) }
  let(:admin) { create(:admin) }
  let!(:cu1) do
    create(
      :content_update,
      app_version: 100, creator: admin, image_url: 'https://www.askzeta.com'
    )
  end
  let!(:cu2) do
    create(
      :content_update,
      app_version: 101, creator: admin, image_url: 'https://www.askzeta.com'
    )
  end
  let!(:cu3) do
    create(
      :content_update,
      app_version: 104, creator: admin, image_url: 'https://www.askzeta.com'
    )
  end
  let!(:cu4) do
    create(
      :content_update,
      app_version: 301, creator: admin, image_url: 'https://www.askzeta.com'
    )
  end
  let!(:cu5) do
    create(
      :content_update,
      app_version: 302, creator: admin, image_url: 'https://www.askzeta.com'
    )
  end
  let!(:cu6) do
    create(
      :content_update,
      app_version: 303, creator: admin, image_url: 'https://www.askzeta.com'
    )
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            app_version: '3.0.2'
          ).count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      context 'who has never seen a content update' do
        it 'returns the expected content updates and updates the last seen up to their current app version' do
          expect(subject.resolve(app_version: '3.0.2').to_a).to eq [
               cu5,
               cu4,
               cu3
             ]
          expect(user.reload.last_seen_content_update_id).to eq cu5.id
        end

        it 'returns the expected content updates for the latest version' do
          expect(subject.resolve(app_version: '3.0.3').to_a).to eq [
               cu6,
               cu5,
               cu4
             ]
          expect(user.reload.last_seen_content_update_id).to eq cu6.id
        end
      end

      context 'who has seen the most recent update' do
        before { user.update(last_seen_content_update_id: cu6.id) }

        it 'returns no new content updates' do
          expect(subject.resolve(app_version: '3.0.3').to_a).to eq []
          expect(user.reload.last_seen_content_update_id).to eq cu6.id
          expect(user.last_app_version).to eq 303
        end
      end

      context 'who has the most recent version and saw the last one' do
        before { user.update(last_seen_content_update_id: cu5.id) }

        it 'returns no new content updates' do
          expect(subject.resolve(app_version: '3.0.3').to_a).to eq [cu6]
          expect(user.reload.last_seen_content_update_id).to eq cu6.id
          expect(user.last_app_version).to eq 303
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query contentUpdates($appVersion: String!) {
          contentUpdates(appVersion: $appVersion) {
            id
            title
            body
            imageUrl
          }
        }
      GRAPHQL
    end

    context 'contentUpdates type' do
      before { user.update(last_seen_content_update_id: cu5.id) }

      let(:response) do
        query(
          query_string,
          variables: { appVersion: '3.0.3' }, context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['contentUpdates']).to eq [
             {
               'id' => cu6.id.to_s,
               'title' => cu6.title,
               'body' => cu6.body,
               'imageUrl' => cu6.image_url
             }
           ]
      end
    end
  end
end

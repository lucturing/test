require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::SendNotification do
  let(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:mutate) { subject.resolve(**params) }
  let(:event_name) { 'upgrade_app' }

  let!(:user) { create(:user, last_app_version: 303) }
  let!(:other_user) { create(:user, last_app_version: 299) }
  let!(:another_user) { create(:user, last_app_version: 298) }
  let!(:yet_another_user) { create(:user, last_app_version: 300) }

  context 'user is not specified' do
    let(:params) { { target_app_version: 300 } }

    it 'triggers the notification for users with an app version lower than the latest',
       :aggregate_failures do
      expect { mutate }.to(
        change { user.activity_events.count }
          .by(0)
          .and(change { other_user.activity_events.count }.by(1))
          .and(change { another_user.activity_events.count }.by(1))
          .and(change { yet_another_user.activity_events.count }.by(0))
      )

      expect(user.activity_events.where(event: event_name).last).to be_nil
      expect(other_user.activity_events.where(event: event_name)).to exist
      expect(another_user.activity_events.where(event: event_name)).to exist
      expect(
        yet_another_user.activity_events.where(event: event_name).last
      ).to be_nil
    end

    context 'target app version is not specified' do
      let(:params) { {} }

      it 'returns an error' do
        expect(mutate).to have_attributes(
          ok: false,
          errors: [
            {
              message: 'must be specified when userId is blank',
              path: %w[attributes targetAppVersion]
            }
          ]
        )
      end
    end
  end

  context 'user is specified' do
    let(:params) { { user_id: user.id } }

    it 'triggers the notification for the specified user',
       :aggregate_failures do
      expect { mutate }.to change { user.activity_events.count }.by(1)

      expect(
        user.activity_events.where(event: event_name).last
      ).to have_attributes(event: event_name)
    end

    context 'user not found' do
      let(:params) { { user_id: User.maximum(:id) + 1 } }

      it 'returns an error' do
        expect(mutate).to have_attributes(
          ok: false,
          errors: [{ message: 'could not be found', path: %w[attributes user] }]
        )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
        mutation adminSendNotification($input: AdminSendNotificationInput!) {
          adminSendNotification(input: $input) {
            ok
            errors {
              path
              message
            }
          }
        }
        GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            user_id: user.id
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(response.data['adminSendNotification']).to eq(
        'ok' => true,
        'errors' => []
      )
    end
  end
end

require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::SendNotification do
  let(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:mutate) { subject.resolve(params) }

  let!(:user) { create(:user) }

  context 'sending upgrade_app event' do
    let(:params) { { event_name: 'upgrade_app', user_id: user.id } }

    it 'triggers the notification for the specified user',
       :aggregate_failures do
      expect { mutate }.to change { user.activity_events.count }.by(1)

      expect(
        user.activity_events.where(event: params[:event_name]).last
      ).to have_attributes(event: params[:event_name])
    end
  end

  context 'user not found' do
    let(:params) { { event_name: 'upgrade_app', user_id: user.id + 1 } }

    it 'returns an error' do
      expect(mutate).to have_attributes(
        ok: false,
        errors: [{ message: 'could not be found', path: %w[attributes user] }]
      )
    end
  end

  context 'unrecognized event' do
    let(:params) { { event_name: 'boop', user_id: user.id } }

    it 'returns an error' do
      expect(mutate).to have_attributes(
        ok: false,
        errors: [{ message: 'is not supported', path: %w[attributes event] }]
      )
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
            event_name: 'upgrade_app',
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

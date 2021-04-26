require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditAlert do
  let(:user) { create(:user) }
  let!(:alert) { create(:alert, user: user) }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'with an unauthenticated user' do
      let(:context) { { current_user: nil } }

      it 'returns an error response' do
        expect(
          subject.resolve(id: alert.id, action: 'dismiss')
        ).to eq OpenStruct.new(
             alert: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the alert cant be found' do
        expect(subject.resolve(id: 1234, action: 'dismiss')).to eq OpenStruct
             .new(
             alert: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'dismisses the alert' do
        expect(alert.status).to eq 'active'
        subject.resolve(id: alert.id, action: 'dismiss')
        expect(alert.reload.status).to eq 'dismissed'
      end

      it 'actions the alert' do
        expect(alert.status).to eq 'active'
        subject.resolve(id: alert.id, action: 'action')
        expect(alert.reload.status).to eq 'actioned'
      end

      it 'deletes the alert' do
        expect(alert.status).to eq 'active'
        subject.resolve(id: alert.id, action: 'delete')
        expect(alert.reload.status).to eq 'deleted'
      end
    end

    describe 'integration' do
      let(:mutation_string) do
        <<-GRAPHQL
          mutation editAlert($input: EditAlertInput!) {
            editAlert(input: $input) {
              alert {
                id
                status
                readAt
                actionedAt
                dismissedAt
              }
              errors {
                message
                path
              }
            }
          }
          GRAPHQL
      end

      let(:alert) { create(:alert, user: user) }

      let(:response) do
        mutation(
          mutation_string,
          variables: { input: { id: alert.id, action: 'dismiss' } },
          context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        Timecop.freeze(Time.current.beginning_of_minute) do
          puts response.inspect
          expect(response.data['editAlert']).to eq(
            {
              'alert' => {
                'id' => alert.id.to_s,
                'status' => 'dismissed',
                'readAt' => nil,
                'actionedAt' => nil,
                'dismissedAt' => Time.current.iso8601
              },
              'errors' => []
            }
          )
        end
      end
    end
  end
end

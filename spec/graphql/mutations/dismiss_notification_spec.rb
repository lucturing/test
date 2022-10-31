require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DismissNotification do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:rollup) { create(:push_rollup) }
  let(:alerts) { create_list(:alert, 4) }
  let!(:events) do
    create_list(:push_event, 3, push_rollup: rollup) do |event, i|
      event.update!(meta: { alert_id: alerts[i].id })
    end
  end
  let(:args) { { id: rollup.id } }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with valid arguments' do
    it 'returns an error-free "ok" response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(ok: true, errors: [])
    end

    it 'dismisses alerts related to the rollup' do
      right_about_now = Time.current.beginning_of_minute
      Timecop.freeze(right_about_now) do
        expect { subject.resolve(**args) }.to change {
            alerts.map { |a| a.reload.dismissed_at }
          }
          .from([nil, nil, nil, nil])
          .to([right_about_now, right_about_now, right_about_now, nil])
      end
    end

    context 'rollup cannot be found' do
      let(:args) { { id: 654_321 } }

      it 'returns an error response' do
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             ok: false,
             errors: [
               {
                 path: %w[attributes pushRollup],
                 message: 'could not be found'
               }
             ]
           )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<~GRAPHQL }
        mutation dismissNotification($input: DismissNotificationInput!) {
          dismissNotification(input: $input) {
            ok
          }
        }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: rollup.id
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      status = response.data.dig('dismissNotification', 'ok')
      expect(status).to eq true
    end
  end
end

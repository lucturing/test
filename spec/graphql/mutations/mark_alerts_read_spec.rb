require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::MarkAlertsRead do
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) { subject.resolve(ids: alert_ids) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }
      let(:alert_ids) { [create(:alert).id] }
      it 'returns an error response' do
        expect(resolve).to have_attributes(
          ok: false,
          errors: [{ message: 'must be signed in', path: %w[attributes user] }]
        )
      end
    end

    context 'with an authenticated user' do
      let!(:alert) { create(:alert, user: user) }
      let!(:alert_ids) { [alert.id] }

      context 'when user owns the alert' do
        it 'returns ok' do
          expect(resolve).to have_attributes(
            ok: true,
            alerts: [alert],
            errors: []
          )
        end

        it 'marks alert read' do
          expect { resolve }.to(change { alert.reload.read_at })
        end
      end

      context 'alert not for user' do
        let!(:alert) { create(:alert, user: partner) }

        it 'returns ok: false' do
          expect(resolve).to have_attributes(
            ok: false,
            alerts: [],
            errors: [
              {
                message: 'could not be found for user',
                path: %w[attributes alert]
              }
            ]
          )
        end
      end

      context 'multiple alerts' do
        let!(:alerts) { create_list :alert, 3, user: user }
        let(:alert_ids) { alerts.pluck(:id) }

        before { Timecop.freeze(Time.current.beginning_of_minute) }
        after { Timecop.return }

        it 'sets read_at on all of em' do
          expect { resolve }.to(change { alerts.map { |a| a.reload.read_at } })
        end

        it 'only sets read_at on unread alerts' do
          alerts.first.update(read_at: 2.days.ago)
          expect { resolve }.to(
            change { alerts.map { |a| a.reload.read_at } }
              .from([2.days.ago, nil, nil])
              .to([2.days.ago, Time.current, Time.current])
          )
        end

        it 'returns ok' do
          expect(resolve).to have_attributes(
            ok: true,
            alerts: alerts,
            errors: []
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation markAlertsRead($input: MarkAlertsReadInput!) {
        markAlertsRead(input: $input) {
          ok
          alerts {
            id
            alertContext
            createdAt
            cta
            event
            subtitle
            title
            status
            readAt
            source {
              ... on Goal {
               id
               archivedAt
               balanceInCents
               completed
               goalType
               emoji
               nickname
               targetAmountInCents
               targetDate
               transferrableType
              }
              ... on Conversation {
                id
              } 
              ... on CheckDeposit {
                id
             }
             ... on Transfer {
                id
             }
           }
          }
          errors {
            message
            path
          }
        }
      }
      GRAPHQL

    let!(:alert) { create(:alert, user: user) }

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            ids: [alert.id]
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(response.data['markAlertsRead']).to eq(
        {
          'ok' => true,
          'alerts' => [
            {
              'alertContext' => 'fyi',
              'createdAt' => alert.created_at.iso8601,
              'cta' => nil,
              'event' => alert.event,
              'id' => alert.id.to_s,
              'readAt' => alert.reload.read_at.iso8601,
              'source' => nil,
              'status' => 'active',
              'subtitle' => nil,
              'title' => alert.title
            }
          ],
          'errors' => []
        }
      )
    end
  end
end

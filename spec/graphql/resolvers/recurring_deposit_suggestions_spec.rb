require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::RecurringDepositSuggestions do
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:txes) { create_list(:tran, 2) }
  let_it_be(:last_payday) { 1.week.ago.to_date }
  let_it_be(:cp) do
    create(
      :counterparty,
      creator: user,
      plaid_access_token: 'abc123',
      linked: true
    )
  end
  let_it_be(:bill_item) do
    RecurringItemStream.create(
      merchant_name: 'HighTown Medical Marijuana',
      last_amount_in_cents: 9999,
      average_amount_in_cents: 5680,
      description: 'The best bud in Alaska',
      frequency: 'MONTHLY',
      last_date: last_payday,
      stream_id: SecureRandom.hex,
      source: cp
    )
  end
  let_it_be(:paycheck_item) do
    create :recurring_item_stream,
           :paycheck,
           merchant_name: 'Sewer Ratz Payroll',
           average_amount_in_cents: 1_000_00,
           last_amount_in_cents: 1_000_00,
           description: 'Sewer Ratz/Dirty Werk Payroll',
           frequency: 'every_other_week',
           last_date: last_payday,
           trans: txes,
           source: account
  end

  let_it_be(:paycheck_stream) do
    create :paycheck_stream,
           :with_incoming_ach_datum,
           account:,
           name: user.name,
           company_name: 'Flounder Inc',
           company_desc: 'Flounder Inc',
           company_external_id: '12345',
           frequency: 'every_other_week',
           day_one: last_payday.wday + 1,
           first_occurrence_at: last_payday - 2.weeks,
           last_occurrence_at: last_payday
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
  end

  before do
    mock_env_key('PAYCHECK_STREAMS_ENABLED', 'true')
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq []
      end
    end

    context 'with an authenticated user' do
      describe 'by team with items for account' do
        context 'paycheck streams disabled' do
          before do
            mock_env_key('PAYCHECK_STREAMS_ENABLED', 'false')
          end
          it 'returns expected paycheck suggestions' do
            response = subject.resolve(team_id: account.team.id)

            expect(response).to match_array(
              [paycheck_item]
            )
          end
        end

        context 'paycheck streams enabled' do
          it 'returns expected paycheck suggestions' do
            response = subject.resolve(team_id: account.team.id)

            expect(response.map(&:to_h)).to match_array(
              [{
                id: paycheck_stream.id,
                average_amount_in_cents: paycheck_stream.average_amount_in_cents,
                frequency: 'every_other_week',
                first_date: paycheck_stream.first_occurrence_at,
                next_predicted_date: paycheck_stream.next_occurrence_at,
                last_amount_in_cents: paycheck_stream.latest_amount_in_cents,
                merchant_name: "Flounder Inc (#{user.name})",
                last_date: paycheck_stream.last_occurrence_at,
                date_editable: false,
                source_type: 'PaycheckStream',
                tx_count: 0,
                flow: 'paycheck',
                category: 'paycheck'
              }]
            )
          end
        end
      end
    end
  end

  describe 'integration' do
    let(:response) do
      query(
        query_string,
        variables: {
          team_id: account.team.id
        },
        context:
      )
    end

    let(:semi_monthly_schema_next_date) do
      last_day = Date.current.end_of_month.day
      Date.current.change(day: Date.current.day > 15 ? last_day : 15)
    end
    let(:other_txes) { create_list(:tran, 2) }
    let(:today_tx) { create_list(:tran, 1, occurred_at: Date.current) }

    let!(:other_paycheck_item) do
      create :recurring_item_stream,
             :paycheck,
             merchant_name: '2x Turtle Payroll',
             average_amount_in_cents: 1_000_00,
             last_amount_in_cents: 1_000_00,
             description: 'I LIKE TURTLES',
             frequency: 'semi_monthly',
             last_date: last_payday,
             trans: other_txes,
             source: account
    end
    let!(:paycheck_item_today) do
      create :recurring_item_stream,
             :paycheck,
             merchant_name: 'I got paid TODAY',
             average_amount_in_cents: 1_000_00,
             last_amount_in_cents: 1_000_00,
             description: 'is payday',
             frequency: 'monthly',
             last_date: Date.current,
             trans: today_tx,
             source: account
    end

    let!(:recurring_deposit) do
      [1, 2].map do |i|
        create(
          :tran,
          account:,
          amount_in_cents: 100_00,
          name: 'Cash Snap',
          occurred_at: i.weeks.ago
        )
      end
    end

    let!(:recurring_transfer) do
      create(
        :recurring_transfer,
        account:,
        amount_in_cents: 100_00,
        frequency: 'monthly',
        to: account,
        from: create(:counterparty, :ach, creator: user, name: 'Bingo')
      )
    end

    context 'using the old GQL API' do
      let(:query_string) { <<-GRAPHQL }
          query paycheckSuggestions($teamId: ID) {
            paycheckSuggestions(teamId: $teamId) {
              id
              averageAmountInCents
              lastAmountInCents
              name
              frequency
              lastDate
              firstDate
              nextPredictedDate
              dateEditable
              sourceType
            }
          }
      GRAPHQL
      it 'should return the expected response' do
        expect(response.data['paycheckSuggestions']).to eq(
          [
            {
              'averageAmountInCents' => 100_00,
              'dateEditable' => false,
              'firstDate' => nil,
              'frequency' => 'monthly',
              'id' => recurring_transfer.id.to_s,
              'lastAmountInCents' => 10_000,
              'lastDate' => nil,
              'name' => 'Bingo',
              'nextPredictedDate' =>
                recurring_transfer.schedule_calc.next_date.iso8601,
              'sourceType' => 'RecurringTransfer'
            },
            {
              'averageAmountInCents' => 100_00,
              'firstDate' => 2.weeks.ago.to_date.iso8601,
              'frequency' => 'weekly',
              'id' => recurring_deposit.first.id.to_s,
              'lastAmountInCents' => 100_00,
              'lastDate' => 1.week.ago.to_date.iso8601,
              'name' => 'Cash Snap',
              'nextPredictedDate' => Date.current.iso8601,
              'dateEditable' => true,
              'sourceType' => 'Tran'
            },
            {
              'averageAmountInCents' => paycheck_stream.average_amount_in_cents,
              'dateEditable' => false,
              'firstDate' => paycheck_stream.first_occurrence_at.iso8601,
              'frequency' => 'every_other_week',
              'id' => paycheck_stream.id.to_s,
              'lastAmountInCents' => paycheck_stream.latest_amount_in_cents,
              'lastDate' => paycheck_stream.last_occurrence_at.iso8601,
              'name' => paycheck_stream.suggested_automation_name,
              'nextPredictedDate' => paycheck_stream.next_occurrence_at.iso8601,
              'sourceType' => 'PaycheckStream'
            }
          ]
        )
      end
    end

    context 'using the new GQL API' do
      let(:query_string) { <<-GRAPHQL }
          query recurringDepositSuggestions($teamId: ID) {
            recurringDepositSuggestions(teamId: $teamId) {
              id
              averageAmountInCents
              lastAmountInCents
              name
              frequency
              lastDate
              firstDate
              nextPredictedDate
              dateEditable
              sourceType
            }
          }
      GRAPHQL

      it 'should return the expected response' do
        expect(response.data['recurringDepositSuggestions']).to eq(
          [
            {
              'averageAmountInCents' => 100_00,
              'dateEditable' => false,
              'firstDate' => nil,
              'frequency' => 'monthly',
              'id' => recurring_transfer.id.to_s,
              'lastAmountInCents' => 10_000,
              'lastDate' => nil,
              'name' => 'Bingo',
              'nextPredictedDate' =>
                recurring_transfer.schedule_calc.next_date.iso8601,
              'sourceType' => 'RecurringTransfer'
            },
            {
              'averageAmountInCents' => 100_00,
              'firstDate' => 2.weeks.ago.to_date.iso8601,
              'frequency' => 'weekly',
              'id' => recurring_deposit.first.id.to_s,
              'lastAmountInCents' => 100_00,
              'lastDate' => 1.week.ago.to_date.iso8601,
              'name' => 'Cash Snap',
              'nextPredictedDate' => Date.current.iso8601,
              'dateEditable' => true,
              'sourceType' => 'Tran'
            },
            {
              'averageAmountInCents' => paycheck_stream.average_amount_in_cents,
              'dateEditable' => false,
              'firstDate' => paycheck_stream.first_occurrence_at.iso8601,
              'frequency' => 'every_other_week',
              'id' => paycheck_stream.id.to_s,
              'lastAmountInCents' => paycheck_stream.latest_amount_in_cents,
              'lastDate' => paycheck_stream.last_occurrence_at.iso8601,
              'name' => paycheck_stream.suggested_automation_name,
              'nextPredictedDate' => paycheck_stream.next_occurrence_at.iso8601,
              'sourceType' => 'PaycheckStream'
            }
          ]
        )
      end

      context 'querying all recurring items' do
        let(:query_string) { <<-GRAPHQL }
          query recurringDepositSuggestions($teamId: ID, $type: String) {
            recurringDepositSuggestions(teamId: $teamId, type: $type) {
              id
              averageAmountInCents
              lastAmountInCents
              name
              frequency
              lastDate
              firstDate
              nextPredictedDate
              dateEditable
              sourceType
            }
          }
        GRAPHQL
        let(:response) do
          query(
            query_string,
            variables: {
              team_id: account.team.id,
              type: 'all'
            },
            context:
          )
        end

        it 'should return the expected response' do
          puts response.errors unless response.errors.blank?
          expect(response.data['recurringDepositSuggestions']).to eq(
            [

              {
                'averageAmountInCents' => 100_00,
                'dateEditable' => false,
                'firstDate' => nil,
                'frequency' => 'monthly',
                'id' => recurring_transfer.id.to_s,
                'lastAmountInCents' => 10_000,
                'lastDate' => nil,
                'name' => 'Bingo',
                'nextPredictedDate' =>
                  recurring_transfer.schedule_calc.next_date.iso8601,
                'sourceType' => 'RecurringTransfer'
              },
              {
                'averageAmountInCents' => 100_00,
                'firstDate' => 2.weeks.ago.to_date.iso8601,
                'frequency' => 'weekly',
                'id' => recurring_deposit.first.id.to_s,
                'lastAmountInCents' => 100_00,
                'lastDate' => 1.week.ago.to_date.iso8601,
                'name' => 'Cash Snap',
                'nextPredictedDate' => Date.current.iso8601,
                'dateEditable' => true,
                'sourceType' => 'Tran'
              },
              {
                'averageAmountInCents' => paycheck_stream.average_amount_in_cents,
                'dateEditable' => false,
                'firstDate' => paycheck_stream.first_occurrence_at.iso8601,
                'frequency' => 'every_other_week',
                'id' => paycheck_stream.id.to_s,
                'lastAmountInCents' => paycheck_stream.latest_amount_in_cents,
                'lastDate' => paycheck_stream.last_occurrence_at.iso8601,
                'name' => paycheck_stream.suggested_automation_name,
                'nextPredictedDate' => paycheck_stream.next_occurrence_at.iso8601,
                'sourceType' => 'PaycheckStream'
              }
            ]
          )
        end
      end

      context 'querying recurring deposit items' do
        let(:query_string) { <<-GRAPHQL }
          query recurringDepositSuggestions($teamId: ID, $type: String) {
            recurringDepositSuggestions(teamId: $teamId, type: $type) {
              id
              averageAmountInCents
              lastAmountInCents
              name
              frequency
              lastDate
              firstDate
              nextPredictedDate
              dateEditable
              category
              sourceType
            }
          }
        GRAPHQL
        let(:response) do
          query(
            query_string,
            variables: {
              team_id: account.team.id,
              type: 'recurring_deposit'
            },
            context:
          )
        end

        it 'should return the expected response' do
          puts response.errors unless response.errors.blank?
          expect(response.data['recurringDepositSuggestions']).to eq(
            [
              {
                'averageAmountInCents' => 100_00,
                'category' => 'transfer',
                'dateEditable' => false,
                'firstDate' => nil,
                'frequency' => 'monthly',
                'id' => recurring_transfer.id.to_s,
                'lastAmountInCents' => 10_000,
                'lastDate' => nil,
                'name' => 'Bingo',
                'nextPredictedDate' =>
                  recurring_transfer.schedule_calc.next_date.iso8601,
                'sourceType' => 'RecurringTransfer'
              },
              {
                'averageAmountInCents' => 100_00,
                'firstDate' => 2.weeks.ago.to_date.iso8601,
                'frequency' => 'weekly',
                'id' => recurring_deposit.first.id.to_s,
                'lastAmountInCents' => 100_00,
                'lastDate' => 1.week.ago.to_date.iso8601,
                'name' => 'Cash Snap',
                'nextPredictedDate' => Date.current.iso8601,
                'dateEditable' => true,
                'category' => 'other expense',
                'sourceType' => 'Tran'
              },
              {
                'averageAmountInCents' => paycheck_stream.average_amount_in_cents,
                'category' => 'paycheck',
                'dateEditable' => false,
                'firstDate' => paycheck_stream.first_occurrence_at.iso8601,
                'frequency' => 'every_other_week',
                'id' => paycheck_stream.id.to_s,
                'lastAmountInCents' => paycheck_stream.latest_amount_in_cents,
                'lastDate' => paycheck_stream.last_occurrence_at.iso8601,
                'name' => paycheck_stream.suggested_automation_name,
                'nextPredictedDate' => paycheck_stream.next_occurrence_at.iso8601,
                'sourceType' => 'PaycheckStream'
              }
            ]
          )
        end
      end
    end
  end
end

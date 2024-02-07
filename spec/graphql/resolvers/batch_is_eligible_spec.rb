require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BatchIsEligible do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:date) { Date.today.iso8601 }
  let(:subject) { described_class.new(object: nil, context: {}, field: nil) }

  describe '#resolve' do
    it 'returns true if todays standard batch has not been run' do
      expect(subject.resolve(date: date)).to eq true
    end

    it 'returns true if todays sameday batch has not been run' do
      expect(
        subject.resolve(date: date, batch_type: 'sameday_transfers')
      ).to eq true
    end

    it 'returns false if todays batch has been run' do
      BatchTracker.create(
        schedule_date: date,
        batch_type: BatchTracker::STANDARD_TRANSFER_KEY,
        scope: BatchTracker::GLOBAL_BATCH_KEY
      )
      expect(subject.resolve(date: date)).to eq false
    end

    context 'for a from and to' do
      let(:cp) { create(:counterparty, creator: user, payment_method: 'ach') }
      let(:goal) { create(:goal, account: account, creator: user) }

      it 'queries the same day if the involved account between from and to is ach and vip' do
        allow_any_instance_of(Account).to receive(:is_vip?).and_return true
        expect(BatchTracker).to receive(:processed?).with(
          batch_type: 'sameday_transfers',
          date: date
        )
        subject.resolve(
          date: date,
          from_type: 'Counterparty',
          from_id: cp.id,
          to_type: 'Goal',
          to_id: goal.id
        )
      end

      it 'queries the standard if the involved account between from and to is ach pull and not vip' do
        expect_any_instance_of(Account).to receive(:is_vip?).and_return false
        expect(BatchTracker).to receive(:processed?).with(
          batch_type: 'standard_transfers',
          date: date
        )
        subject.resolve(
          date: date,
          from_type: 'Counterparty',
          from_id: cp.id,
          to_type: 'Goal',
          to_id: goal.id
        )
      end

      it 'queries the standard if the involved account between from and to is ach push and vip' do
        allow_any_instance_of(Account).to receive(:is_vip?).and_return true
        expect(BatchTracker).to receive(:processed?).with(
          batch_type: 'standard_transfers',
          date: date
        )
        subject.resolve(
          date: date,
          to_type: 'Counterparty',
          to_id: cp.id,
          from_type: 'Goal',
          from_id: goal.id
        )
      end

      it 'returns true if todays batch has been run but the counterparty is astra' do
        BatchTracker.create(
          schedule_date: date,
          batch_type: BatchTracker::STANDARD_TRANSFER_KEY,
          scope: BatchTracker::GLOBAL_BATCH_KEY
        )
        expect(
          subject.resolve(
            date: date,
            to_type: 'Counterparty',
            to_id: cp.id,
            from_type: 'Goal',
            from_id: goal.id
          )
        ).to eq false
        cp.update(context: 'astra')
        expect(
          subject.resolve(
            date: date,
            to_type: 'Counterparty',
            to_id: cp.id,
            from_type: 'Goal',
            from_id: goal.id
          )
        ).to eq true
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query batchIsEligible($date: ISO8601Date!) {
          batchIsEligible(date: $date)
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: { date: date }, context: {})
    end

    it 'should return the expected response' do
      expect(response.data['batchIsEligible']).to eq true
    end
  end
end

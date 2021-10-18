require 'rails_helper'

RSpec.describe CheckDeposits::CompletionEstimator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:t) { Time.current }
  let(:check_deposit) do
    create(
      :check_deposit,
      to: account,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: t,
      account: account
    )
  end

  let!(:tx) do
    create(
      :tran,
      account: account,
      check_deposit: check_deposit,
      created_at: Time.now.utc.end_of_day
    )
  end

  let(:subject) { described_class.new(check_deposit: check_deposit) }

  describe '#update' do
    it 'updates the completion estimate' do
      expected = Date.parse('2020-12-09')
      expect(subject).to receive(:estimate).and_return expected
      subject.update
      expect(check_deposit.reload.completion_estimate).to eq expected
    end
  end

  describe '#estimate' do
    it 'uses the submitted date if there is no transaction' do
      Timecop.freeze(DateTime.parse('2020-12-07 8:00:00 UTC')) do
        check_deposit.update(submitted_at: Time.current)
        tx.destroy
        expect(subject.estimate).to eq Date.parse('2020-12-14')
      end
    end

    context 'for an account over the age threshold' do
      before { account.update(created_at: Date.parse('2020-10-01')) }

      it 'returns the expected date (Wednesday)' do
        Timecop.freeze(DateTime.parse('2020-12-07 8:00:00 UTC')) do
          tx.update(occurred_at: Date.current)
          expected = Date.parse('2020-12-09')

          expect(subject.estimate.to_date).to eq expected
        end
      end

      it 'returns the expected date (falls on a Saturday)' do
        Timecop.freeze(DateTime.parse('2020-12-10 8:00:00 UTC')) do
          tx.update(occurred_at: Date.current)
          expected = Date.parse('2020-12-14')

          expect(subject.estimate.to_date).to eq expected
        end
      end

      it 'returns the expected date (falls on a Sunday)' do
        Timecop.freeze(DateTime.parse('2020-12-10 8:00:00 UTC')) do
          tx.update(occurred_at: Date.current)
          expected = Date.parse('2020-12-14')

          expect(subject.estimate.to_date).to eq expected
        end
      end
    end
  end
end

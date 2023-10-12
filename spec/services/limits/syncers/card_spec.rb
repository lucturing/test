require 'rails_helper'

RSpec.describe Limits::Syncers::Card do
  let(:card) do
    create(
      :card,
      :virtual,
      :activated,
      tp_id: 'abc123',
      daily_limit: daily_limit
    )
  end
  let(:lr) { card.limit_restrictions.find_by(period: :day) }
  let(:daily_limit) { rand(100_00..2500_00) }
  let(:limit_in_dollars) { '%.2f' % (daily_limit / 100.0) }

  subject { described_class.new(card: card) }

  describe '#process', :include_vault_client do
    it 'makes the correct call to TP' do
      expect(vault_client.card_api).to receive(:update).with(
        id: card.tp_id,
        params: {
          card_controls: {
            name: 'daily_spending_limit',
            controls: [
              {
                type: 'spend_limit',
                version: 1,
                amount: limit_in_dollars,
                interval: 'daily',
                timezone: 'America/New_York',
                rollover_time: '00:00'
              },
              {
                mccs: ['5542'],
                restriction: 'disallow',
                type: 'merchant_restriction',
                version: 1
              },
              {
                type: 'withdrawal_limit',
                version: 1,
                interval: 'daily',
                amount: '500.00',
                timezone: 'America/New_York',
                rollover_time: '00:00'
              }
            ]
          }
        }
      )
      subject.process(autoverify: false)
    end

    it 'sets the sync timestamp' do
      expect { subject.process(autoverify: false) }.to change {
          lr.reload.last_synced_at
        }
        .from(nil)
        .to(a_kind_of(Time))
    end

    it 'verifies the sync if specified' do
      expect(subject).to receive(:verify_sync)
      subject.process
    end

    context 'tp failure' do
      let(:card_create_response) do
        Vault::Responses::Generic.new(OpenStruct.new(status: 400, body: '{}'))
      end

      before do
        expect(subject).to receive(:update_response)
          .at_least(1)
          .times.and_return card_create_response
      end

      it 'raises an error' do
        expect { subject.process }.to raise_error(Limits::Sync::SyncError)
      end

      it 'does not set the sync timestamp' do
        expect(lr.reload.last_synced_at).to be nil
        expect { subject.process }.to raise_error(Limits::Sync::SyncError)
        expect(lr.reload.last_synced_at).to be nil
      end
    end
  end

  describe '#verify_sync' do
    it 'enqueues the job to retry if the sync doesnt match' do
      expect(lr.limited_object).to receive(:tp_data).and_return(
        OpenStruct.new(
          'card_controls' => {
            'controls' => [
              { 'type' => 'merchant_restriction' },
              { 'type' => 'withdrawal_limit' }
            ]
          }
        )
      )
      expect_any_instance_of(LimitRestriction).to receive(:enqueue_tp_sync)
      subject.verify_sync
    end

    it 'doesnt enqueue the job to retry if the sync matches' do
      lr.update(restricted_mccs: [])
      expect(lr.limited_object).to receive(:tp_data).and_return(
        OpenStruct.new(
          'card_controls' => {
            'controls' => [
              { 'type' => 'spend_limit' },
              { 'type' => 'withdrawal_limit' }
            ]
          }
        )
      )
      expect_any_instance_of(LimitRestriction).to_not receive(:enqueue_tp_sync)
      subject.verify_sync
    end
  end

  describe '#controls' do
    it 'returns the spend limit baseline' do
      lr.update(restricted_mccs: [])
      expect(subject.controls).to eq(
        [
          {
            type: 'spend_limit',
            version: 1,
            amount: limit_in_dollars,
            interval: 'daily',
            timezone: 'America/New_York',
            rollover_time: '00:00'
          },
          {
            type: 'withdrawal_limit',
            version: 1,
            interval: 'daily',
            amount: '500.00',
            timezone: 'America/New_York',
            rollover_time: '00:00'
          }
        ]
      )
    end

    it 'returns the spend limit baseline with monthly too' do
      card.limit_restrictions.create(
        limit_type: card.limit_type,
        amount_in_cents: 7500_00,
        period: LimitRestriction::PERIOD_MONTH
      )
      lr.update(restricted_mccs: [])
      expect(subject.controls).to eq(
        [
          {
            type: 'spend_limit',
            version: 1,
            amount: limit_in_dollars,
            interval: 'daily',
            timezone: 'America/New_York',
            rollover_time: '00:00'
          },
          {
            type: 'spend_limit',
            version: 1,
            amount: '7500.00',
            interval: 'monthly',
            timezone: 'America/New_York',
            rollover_time: '00:00'
          },
          {
            type: 'withdrawal_limit',
            version: 1,
            interval: 'daily',
            amount: '500.00',
            timezone: 'America/New_York',
            rollover_time: '00:00'
          }
        ]
      )
    end

    it 'returns the spend limit baseline and merchant restriction if specified' do
      lr.update(restricted_mccs: [5542])
      expect(subject.controls).to eq(
        [
          {
            type: 'spend_limit',
            version: 1,
            amount: limit_in_dollars,
            interval: 'daily',
            rollover_time: '00:00',
            timezone: 'America/New_York'
          },
          {
            type: 'merchant_restriction',
            version: 1,
            restriction: 'disallow',
            mccs: ['5542']
          },
          {
            type: 'withdrawal_limit',
            version: 1,
            interval: 'daily',
            amount: '500.00',
            timezone: 'America/New_York',
            rollover_time: '00:00'
          }
        ]
      )
    end
  end
end

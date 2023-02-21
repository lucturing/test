require 'rails_helper'

RSpec.describe Tiers::Enablers::DirectDeposit do
  let!(:account) { create(:account) }
  let!(:tx) do
    create(
      :tran,
      account: account,
      direct_deposit: true,
      amount_in_cents: 1200_00
    )
  end
  let!(:offer) { create :referral_offer, code: ::ReferralOffer::SOLO_PASS }
  let(:subject) { described_class.new(obj: account, opts: { tran_id: tx.id }) }

  describe '#process' do
    it 'creates a new account snapshot for next month and flags it' do
      expect { subject.process }.to change(
        account.monthly_account_snapshots,
        :count
      ).by(1)
      expect(subject.snapshot.month).to eq (tx.occurred_at + 1.month).month
      expect(subject.snapshot.year).to eq (tx.occurred_at + 1.month).year
      expect(subject.snapshot.dd_payroll).to eq true
      expect(subject.snapshot.dd_payroll_set_at).to_not eq nil
      expect(
        subject.snapshot.interest_rate
      ).to eq Account::DD_TIER_INTEREST_RATE
    end

    it 'creates a new account snapshot for next month and flags it but with no interest' do
      account.update(interest_eligible: false)
      expect { subject.process }.to change(
        account.monthly_account_snapshots,
        :count
      ).by(1)
      expect(subject.snapshot.month).to eq (tx.occurred_at + 1.month).month
      expect(subject.snapshot.year).to eq (tx.occurred_at + 1.month).year
      expect(subject.snapshot.dd_payroll).to eq true
      expect(subject.snapshot.dd_payroll_set_at).to_not eq nil
      expect(subject.snapshot.interest_rate).to eq 0
    end

    it 'enables the expected features' do
      account.bank_features.map(&:disable!)
      expect(account.bank_features.find_by(name: 'mrdc').active?).to eq false
      expect(account.bank_features.find_by(name: 'wires').active?).to eq false
      subject.process
      expect(account.bank_features.find_by(name: 'mrdc').active?).to eq true
      expect(account.bank_features.find_by(name: 'wires').active?).to eq true
    end

    it 'enables the expected referral(s)' do
      expect { subject.process }.to change {
          account.owners.map { |u|
            u
              .reload
              .active_referral_links
              .joins(:referral_offer)
              .where(referral_offer: { code: ::ReferralOffer::SOLO_PASS })
              .count
          }
        }
        .from([0, 0])
        .to([1, 1])
    end

    it 'notifies the owners' do
      account.account_ownerships.last.destroy
      owner = account.owners.last

      expect(ActivityEvent).to receive(:create)
        .with(
          user: owner,
          event: 'vip_enabled',
          meta: {
            team_id: account.team.id,
            tran_id: tx.id
          }
        )
        .and_call_original
      subject.process
    end

    it 'doesnt notify the owners if the account is currently on dd tier' do
      account.monthly_account_snapshots.create(
        month: tx.occurred_at.month,
        year: tx.occurred_at.year,
        dd_payroll: true
      )

      expect { subject.process }.to_not change(ActivityEvent, :count)
    end

    it 'doesnt notify the owners if the account is interest ineligible' do
      account.update(interest_eligible: false)

      expect { subject.process }.to_not change(ActivityEvent, :count)
    end
  end
end

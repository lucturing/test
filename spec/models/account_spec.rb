# == Schema Information
#
# Table name: accounts
#
#  id                                        :bigint           not null, primary key
#  account_number_archive                    :string
#  account_type                              :string           default("joint"), not null
#  ach_trusted_at                            :datetime
#  bank_client                               :string           default("miser"), not null
#  bill_reserve_target_in_cents              :integer          default(0), not null
#  bill_reserve_window_days                  :integer          default(14), not null
#  cards_issued_at                           :datetime
#  category                                  :string           default("checking"), not null
#  close_requested_at                        :datetime
#  close_requester_type                      :string
#  closed_at                                 :datetime
#  closed_for_fraud                          :boolean          default(FALSE), not null
#  closer_type                               :string
#  closure_initiated_by                      :string
#  closure_reason                            :string
#  closure_workflow                          :string           default("standard")
#  consecutive_overdraft_days                :integer          default(0), not null
#  consecutive_zero_balance_days             :integer          default(0), not null
#  default_interest_rate                     :decimal(5, 5)    default(0.0), not null
#  demo                                      :boolean          default(FALSE), not null
#  deprecated_enabled_bank_features          :text             default([]), not null, is an Array
#  environment_setup_at                      :datetime
#  first_ach_deposit_available_at            :datetime
#  first_ach_deposit_posted_at               :datetime
#  first_ach_deposit_processed_at            :datetime
#  first_debited_at                          :datetime
#  first_direct_deposit_at                   :datetime
#  first_transaction_at                      :datetime
#  first_transfer_scheduled_at               :datetime
#  forex_exempt                              :boolean          default(FALSE), not null
#  funding_transfer_completed                :boolean          default(FALSE)
#  initially_funded_at                       :datetime
#  interest_disabled_at                      :datetime
#  interest_eligible                         :boolean          default(TRUE), not null
#  last_available_balance                    :integer          default(0), not null
#  last_balance_updates_at                   :datetime
#  last_current_balance                      :integer          default(0), not null
#  last_transaction_posted_at                :datetime
#  last_updated_at                           :datetime
#  lock_reason                               :text
#  lock_type                                 :string
#  mask                                      :integer
#  name                                      :string
#  nickname                                  :string           default("Available to Spend"), not null
#  notification_meta                         :jsonb            not null
#  pause_source_updates                      :boolean          default(FALSE)
#  possible_close_date                       :date
#  product_code                              :string           default("personal_checking"), not null
#  qualified_for_referral_full_conversion_at :datetime
#  risk_score                                :string           default("standard"), not null
#  risk_score_admin_override                 :boolean          default(FALSE), not null
#  rolling_avg_available_amount_in_cents     :integer
#  routing_number_archive                    :string
#  status                                    :string           not null
#  tier                                      :string
#  tp_funded                                 :boolean
#  tp_locked                                 :boolean
#  tp_type                                   :string
#  virtual_cards_issued_at                   :datetime
#  zeta_locked_at                            :datetime
#  zeta_pay_eligible                         :boolean          default(FALSE), not null
#  created_at                                :datetime
#  updated_at                                :datetime
#  account_application_id                    :integer          not null
#  bank_id                                   :integer
#  close_requester_id                        :integer
#  closer_id                                 :integer
#  deprecated_household_id                   :integer
#  funding_transfer_id                       :integer
#  tp_id                                     :string           not null
#
# Indexes
#
#  index_accounts_on_account_application_id      (account_application_id)
#  index_accounts_on_bank_id                     (bank_id)
#  index_accounts_on_cards_issued_at             (cards_issued_at)
#  index_accounts_on_close_requested_at          (close_requested_at)
#  index_accounts_on_closed_at                   (closed_at)
#  index_accounts_on_closed_for_fraud            (closed_for_fraud)
#  index_accounts_on_consecutive_overdraft_days  (consecutive_overdraft_days)
#  index_accounts_on_demo                        (demo)
#  index_accounts_on_deprecated_household_id     (deprecated_household_id)
#  index_accounts_on_first_debited_at            (first_debited_at)
#  index_accounts_on_first_transaction_at        (first_transaction_at)
#  index_accounts_on_last_updated_at             (last_updated_at)
#  index_accounts_on_lock_type                   (lock_type)
#  index_accounts_on_risk_score                  (risk_score)
#  index_accounts_on_tier                        (tier)
#  index_accounts_on_tp_id                       (tp_id) UNIQUE
#  index_accounts_on_zeta_locked_at              (zeta_locked_at)
#

require 'rails_helper'
require 'support/shared_examples/a_migratable_model'
require 'support/shared_examples/a_product_testable_model'

RSpec.describe Account, type: :model do
  let(:account) { create(:account) }
  let(:standard_apy) { Account.new.default_interest_rate * 100 }

  it { should have_one(:internal_counterparty) }
  it { should belong_to(:funding_transfer).optional }

  it_behaves_like 'a migratable model' do
    let(:first_record) { create(:account) }
    let(:second_record) { create(:account) }
  end

  it_behaves_like 'a product testable model' do
    subject { create :account }
  end

  before do
    allow_any_instance_of(Pusher::Client).to receive(:trigger).and_return true
  end

  describe '#set_default_interest_rate' do
    let(:account) do
      Account.new(
        account_application: build(:account_application),
        tp_id: 'abc123',
        status: 'open',
        bank: create(:bank),
        default_interest_rate: nil
      )
    end

    it 'is called on before_create' do
      expect(account).to receive(:set_default_interest_rate).and_call_original
      account.save
    end
    it 'sets the default appropriately' do
      expect(account.default_interest_rate).to eq nil
      account.save
      expect(account.default_interest_rate).to eq Account::DEFAULT_INTEREST_RATE
    end

    it 'sets interest to 0% if ineligible' do
      account.interest_eligible = false
      account.save
      expect(account.default_interest_rate).to eq 0
    end
  end

  describe '#create_internal_counterparty', :include_vault_client do
    let(:account) { create(:account) }
    let!(:routing_number) { '123456789' }
    let!(:account_number) { '012301230' }

    before do
      allow(account).to receive(:tp_data).and_return(
        OpenStruct.new(
          name: 'im a bank account',
          routing_number: routing_number,
          account_number: account_number
        )
      )
    end

    context 'account does not yet have an internal counterparty' do
      it 'creates the counterparty in TP' do
        expect(account.create_internal_counterparty).to be_kind_of(Counterparty)
      end
    end
  end

  describe '#setup_environment', :include_vault_client do
    let(:account) do
      Account.new(
        account_application: build(:account_application),
        tp_id: 'abc123',
        status: 'open',
        bank: create(:bank)
      )
    end

    it 'is called on create' do
      expect(account.persisted?).to eq false
      expect(account).to receive(:setup_environment)
      account.save
    end

    it 'processes the environment' do
      es = Accounts::EnvironmentSetup.new(account: account)
      expect(es).to receive(:process)

      expect(Accounts::EnvironmentSetup).to receive(:new).with(
        account: account
      ).and_return es
      account.save
    end

    context 'expected limit restrictions' do
      # Putting this test in here b/c its vital to system functionality.

      before { account.save }

      %w[ach_debit ach_credit mrdc check_issue wire].map do |t|
        %w[day week month].map do |period|
          it "has a limit restriction for #{t} for #{period}" do
            expect(
              account
                .limit_restrictions
                .where(period: period, limit_type: t)
                .count
            ).to eq 1
          end
        end
      end
    end
  end

  describe '#mark_first_tranasction' do
    let(:tx) { create(:tran, account: account) }

    it 'requires an argument' do
      expect { account.mark_first_transaction }.to raise_error ArgumentError
    end

    it 'updates the timestamp on the account' do
      expect { account.mark_first_transaction(transaction: tx) }.to change(
        account,
        :first_transaction_at
      ).to(tx.occurred_at)
    end
  end

  describe '#instrument_update' do
    it 'is called on update' do
      expect(account).to receive(:instrument_update)
      account.update!(name: 'lolcats')
    end

    describe 'balance information' do
      let(:user) { account.users.first }
      let(:partner) { account.users.last }
      let(:message_handler) { double(:message_handler, do_stuff_with: nil) }
      let!(:subscriber) do
        Notifications::Event.subscribe(
          Notifications::Event::ACCOUNT_UPDATED
        ) { |payload| message_handler.do_stuff_with(payload.to_h) }
      end
      after { Notifications::Event.unsubscribe(subscriber) }

      context 'when balance has not changed' do
        it 'instruments an event for each account owner' do
          account.update!(name: 'New Kitten Fund')

          expect(message_handler).to have_received(:do_stuff_with)
            .with(id: account.id, user_id: user.id, balance_changed?: false)
            .once
          expect(message_handler).to have_received(:do_stuff_with)
            .with(id: account.id, user_id: partner.id, balance_changed?: false)
            .once
        end
      end

      context 'when balance has changed' do
        it 'instruments an event for each account owner' do
          account.update!(last_available_balance: 1_000_000)

          expect(message_handler).to have_received(:do_stuff_with)
            .with(id: account.id, user_id: user.id, balance_changed?: true)
            .once
          expect(message_handler).to have_received(:do_stuff_with)
            .with(id: account.id, user_id: partner.id, balance_changed?: true)
            .once
        end
      end
    end
  end

  describe '#issue_physical_cards' do
    let(:user) { account.users.first }
    let(:partner) { account.users.last }

    before do
      partner.destroy
      account.bank.update(physical_cards: true, virtual_cards: true)
    end

    it 'issues the cards' do
      expect(Accounts::IssueCards).to receive(:new)
        .with(account: account, modality: 'physical')
        .and_call_original
      account.issue_physical_cards
    end
  end

  describe '#issue_virtual_cards' do
    let(:user) { account.users.first }
    let(:partner) { account.users.last }
    let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }
    before { partner.destroy }

    context 'miser' do
      before { account.update(bank_client: Vault::Client::TP_MISER_KEY) }

      it 'doesnt issue cards' do
        expect(account.bank_client).to eq Vault::Client::TP_MISER_KEY
        expect { account.issue_virtual_cards }.to change(
          CardIssueRecord,
          :count
        ).by(0)
      end
    end

    context 'fbo' do
      let(:account) { create(:account, bank_client: Vault::Client::TP_FBO_KEY) }

      before { account.bank.update(physical_cards: true, virtual_cards: true) }

      it 'issues the cards' do
        expect(account.virtual_cards_issued_at).to eq nil
        account.users.map do |u|
          iiv = Cards::InstantIssueVirtual.new(account: account, user: u)
          expect(iiv).to receive(:process)
          expect(Cards::InstantIssueVirtual).to receive(:new).with(
            account: account,
            user: u,
            auto_activate: true
          ).and_return iiv
        end

        account.issue_virtual_cards
        expect(account.virtual_cards_issued_at).to_not eq nil
      end
    end
  end

  describe '#update_consecutive_overdraft_days' do
    let!(:account) { create(:account, last_current_balance: -100) }

    it 'should update to 0 if there are no snapshots' do
      expect { account.update_consecutive_overdraft_days }.to_not change(
                      account,
                      :consecutive_overdraft_days
                    )
    end

    it 'should update to 1 if under the correct environment' do
      create(:balance_snapshot, obj: account, current_balance: -100)
      expect { account.update_consecutive_overdraft_days }.to change(
        account,
        :consecutive_overdraft_days
      ).to(1)
    end

    it 'should update to 3 if under the correct environment' do
      create(:balance_snapshot, obj: account, current_balance: -100)
      create(
        :balance_snapshot,
        obj: account,
        current_balance: -100,
        recorded_at: 1.days.ago
      )
      create(
        :balance_snapshot,
        obj: account,
        current_balance: -100,
        recorded_at: 2.days.ago
      )

      expect { account.update_consecutive_overdraft_days }.to change(
        account,
        :consecutive_overdraft_days
      ).to(3)
    end

    it 'should update to 0 if balance resets' do
      account.update(last_current_balance: 1, consecutive_overdraft_days: 1)
      create(:balance_snapshot, obj: account, current_balance: -100)
      expect { account.update_consecutive_overdraft_days }.to change(
        account,
        :consecutive_overdraft_days
      ).to(0)
    end
  end

  describe '#update_consecutive_zero_balance_days' do
    let!(:account) { create(:account, last_current_balance: 0) }

    it 'should update to 0 if there are no snapshots' do
      expect { account.update_consecutive_zero_balance_days }.to_not change(
                      account,
                      :consecutive_zero_balance_days
                    )
    end

    it 'should update to 1 if under the correct environment' do
      create(:balance_snapshot, obj: account, current_balance: 0)
      expect { account.update_consecutive_zero_balance_days }.to change(
        account,
        :consecutive_zero_balance_days
      ).to(1)
    end

    it 'should update to 3 if under the correct environment' do
      create(:balance_snapshot, obj: account, current_balance: 0)
      create(
        :balance_snapshot,
        obj: account,
        current_balance: 0,
        recorded_at: 1.days.ago
      )
      create(
        :balance_snapshot,
        obj: account,
        current_balance: 0,
        recorded_at: 2.days.ago
      )

      expect { account.update_consecutive_zero_balance_days }.to change(
        account,
        :consecutive_zero_balance_days
      ).to(3)
    end

    it 'should update to 0 if balance resets' do
      account.update(last_current_balance: 1, consecutive_zero_balance_days: 1)
      create(:balance_snapshot, obj: account, current_balance: -100)
      expect { account.update_consecutive_zero_balance_days }.to change(
        account,
        :consecutive_zero_balance_days
      ).to(0)
    end
  end

  describe '#track_product_test_events' do
    it 'tracks no events by default' do
      expect {
        account.update!(initially_funded_at: Time.current)
      }.to_not change { ProductTestEvent.count }
    end

    context 'enrolled in product test FUNDING_FLOW_V3' do
      let!(:product_test) do
        create :product_test,
               :active,
               scope: :account,
               name: ProductTests::Name::FUNDING_FLOW_V3
      end
      let!(:assignment) do
        create :product_test_assignment,
               participant: account,
               product_test: product_test
      end

      it 'tracks an event for funded' do
        expect { account.update!(initially_funded_at: Time.current) }.to(
          change { ProductTestEvent.count }.by(1)
        )
      end

      it 'tracks an event for transfer scheduled' do
        expect { account.update!(first_transfer_scheduled_at: Time.current) }
          .to(change { ProductTestEvent.count }.by(1))
      end
    end
  end

  context 'when an account has funding initiated for the first time' do
    let!(:account) { create :account, initially_funded_at: nil }

    context 'first transfer scheduled' do
      it 'sets the teams feature adoption level' do
        expect { account.update!(first_transfer_scheduled_at: Time.current) }
          .to(change { account.team.reload.feature_adoption_level })
      end
    end

    context 'initially funded' do
      it 'sets the teams feature adoption level' do
        expect { account.update!(initially_funded_at: Time.current) }.to(
          change { account.team.reload.feature_adoption_level }
        )
      end
    end
  end

  context 'when qualifying direct deposit is recorded for the first time' do
    let!(:account) { create :account }
    let!(:some_other_log) { create :referral_log, :converted }

    context 'no referrals recorded for primary user' do
      it 'does not affect any existing referral logs' do
        expect {
          account.update!(
            qualified_for_referral_full_conversion_at: Time.current
          )
        }.to_not change { ReferralLog.all.map(&:attributes) }
      end
    end

    context 'with converted referrals related to this account' do
      let!(:referral_log) do
        create :referral_log, :converted, referred_user: account.primary_user
      end

      it 'updates the referral log to a full conversion' do
        expect do
          account.update!(
            qualified_for_referral_full_conversion_at: Time.current
          )
        end.to(
          change { referral_log.reload.converted_full_at }
            .from(nil)
            .to(a_kind_of(Time))
        )
      end
    end
  end

  describe '#apy' do
    let(:account) { create :account, default_interest_rate: 0.002 }

    let!(:snapshot) do
      account.monthly_account_snapshots.create(
        month: Date.today.month,
        year: Date.today.year,
        interest_rate: apy
      )
    end
    let(:apy) { standard_apy / 100 }

    it 'returns the % number version of the interest rate' do
      expect(account.apy).to eq standard_apy
    end

    context 'when the account is on dd tier' do
      let(:apy) { 0.0159 }

      it 'returns the correct percent' do
        expect(account.apy).to eq 1.59
      end
    end

    describe '#apy_string' do
      let(:account) { create :account, default_interest_rate: 0.002 }

      it 'returns the stringified % with 2 decimal places of the apy' do
        expect(account.apy_string).to eq '%.2f' % standard_apy
      end
    end
  end

  describe '#update_trust_level' do
    it 'invokes the trust checker' do
      checker = Accounts::TrustChecker.new(account: account)
      expect(checker).to receive(:process)
      expect(Accounts::TrustChecker).to receive(:new).with(
        account: account
      ).and_return checker
      account.update_trust_level
    end
  end

  describe 'default card products' do
    let!(:joint_virtual_card_product) do
      create(
        :card_product,
        default: true,
        modality: 'virtual',
        eligible_joint: true,
        eligible_individual: false
      )
    end

    let!(:individual_virtual_card_product) do
      create(
        :card_product,
        default: true,
        modality: 'virtual',
        eligible_individual: true,
        eligible_joint: false
      )
    end

    let!(:joint_physical_card_product) do
      create(
        :card_product,
        default: true,
        modality: 'physical',
        eligible_joint: true,
        eligible_individual: false
      )
    end

    let!(:individual_physical_card_product) do
      create(
        :card_product,
        default: true,
        modality: 'physical',
        eligible_individual: true,
        eligible_joint: false
      )
    end

    describe '#default_virtual_card_product' do
      context 'for a joint account' do
        let(:account) { create :account, :joint }

        it 'returns the joint virtual card product' do
          expect(account.default_virtual_card_product).to eq(
            joint_virtual_card_product
          )
        end
      end

      context 'for a individual account' do
        let(:account) { create :account, :individual }

        it 'returns the individual virtual card product' do
          expect(account.default_virtual_card_product.id).to eq(
            individual_virtual_card_product.id
          )
        end
      end
    end

    describe '#default_physical_card_product' do
      context 'for a joint account' do
        let(:account) { create :account, :joint }

        it 'returns the joint physical card product' do
          expect(account.default_physical_card_product.id).to eq(
            joint_physical_card_product.id
          )
        end
      end

      context 'for a individual account' do
        let(:account) { create :account, :individual }

        it 'returns the individual physical card product' do
          expect(account.default_physical_card_product.id).to eq(
            individual_physical_card_product.id
          )
        end
      end
    end
  end

  describe '#update_virtual_card_initial_limits' do
    it 'does nothing if the account has no virtual cards' do
      expect(account.update_virtual_card_initial_limits).to eq nil
    end

    context 'with a virtual card' do
      let!(:card) do
        create(
          :card,
          modality: 'virtual',
          account: account,
          user: account.users.first
        )
      end

      it 'does nothing if theres no transaction' do
        expect(card.updated_initial_limit_at).to eq nil
        account.update_virtual_card_initial_limits
        expect(card.reload.update_initial_limit_at).to eq nil
        expect(card.updated_initial_limit_at).to eq nil
      end

      it 'instantly triggers updating risk limits on the card if a non transfer credit trans is present as the first credit' do
        expect(card.updated_initial_limit_at).to eq nil
        tx = create(:tran, amount_in_cents: 10_000, account: account)
        account.update_virtual_card_initial_limits
        expect(card.reload.updated_initial_limit_at).to_not eq nil
      end

      it 'sets the cards limit update time to 12 hours from that initial credit if Zeta was ODFI' do
        expect(card.update_initial_limit_at).to eq nil
        expect(card.updated_initial_limit_at).to eq nil
        xfer =
          create(
            :transfer,
            amount_in_cents: 10_000,
            from: create(:counterparty, creator: account.users.first),
            to: account,
            process_on: Date.today,
            creator: account.users.first
          )
        tx =
          create(
            :tran,
            amount_in_cents: 10_000,
            account: account,
            transfer_id: xfer.id
          )
        account.update_virtual_card_initial_limits
        expect(card.reload.update_initial_limit_at).to eq (
             tx.bank_timestamp + 12.hours
           )
        expect(card.updated_initial_limit_at).to eq nil
      end
    end
  end
end

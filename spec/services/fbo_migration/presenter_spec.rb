require 'rails_helper'

RSpec.describe FboMigration::Presenter do
  let!(:user) do
    create :user, :with_account, :with_partner, account_bank_client: 'miser'
  end
  let(:account) { user.main_account }
  let(:counterparty) do
    create(
      :counterparty,
      creator: user,
      account: account,
      bank_client: Vault::Client::TP_MISER_KEY
    )
  end
  subject { described_class.present(user) }

  before do
    # counterparty finding is time based
    account.update(created_at: 10.minutes.ago)
  end

  context 'unstarted migration with no opt-in' do
    it 'presents an empty state' do
      expect(subject).to have_attributes(
        user: user,
        status: described_class::REQUIRES_OPT_IN,
        settings:
          an_object_having_attributes(
            goal_count: 0,
            bill_count: 0,
            has_custom_rules: false
          ),
        funds_transfer:
          an_object_having_attributes(
            counterparty_count: 0,
            checks: [],
            ach: [],
            transfers: [],
            outstanding_partner_transfers: [],
            moved_partner_transfers: [],
            available_account_balance: 0,
            checks_total: 0,
            payments_total: 0,
            bank_hold_total: 0,
            total: 0
          )
      )
    end
  end

  context 'unstarted migration with incomplete opt-in' do
    let!(:migration) { user.create_fbo_pending_migration!(account: account) }

    it 'presents an empty state' do
      expect(subject.status).to eq described_class::REQUIRES_OPT_IN
    end
  end

  context 'completed opt-in & account present' do
    let!(:migration) do
      user.create_fbo_pending_migration!(
        account: account,
        ssn_token: 'tkn_123abcwowee',
        ssn_last_4: '4321'
      )
    end

    let!(:fbo_account) do
      create :account, bank_client: :fbo, owners: [user, user.partner]
    end

    it 'presents an empty state' do
      expected_ft =
        OpenStruct.new(
          counterparty_count: 0,
          checks: [],
          ach: [],
          transfers: [],
          outstanding_partner_transfers: [],
          moved_partner_transfers: [],
          available_account_balance: 0,
          checks_total: 0,
          payments_total: 0,
          bank_hold_total: 0,
          transfer_total: 0,
          total: 0
        )
      expect(subject).to have_attributes(
        user: user,
        status: FboPendingMigration.statuses[:unstarted],
        settings:
          OpenStruct.new(goal_count: 0, bill_count: 0, has_custom_rules: false),
        funds_transfer: expected_ft
      )
    end

    describe 'settings' do
      context 'account has goals' do
        let!(:user_goals) do
          create_list :goal, 3, creator: user, account: account
        end
        let!(:partner_goals) do
          create_list :goal, 2, creator: user.partner, account: account
        end

        it 'populates goal count' do
          expect(subject.settings).to have_attributes(
            goal_count: 5,
            bill_count: 0,
            has_custom_rules: false
          )
        end
      end

      context 'user has bills' do
        let!(:bills) { create_list :bill, 2, creator: user, account: account }
        let!(:partner_bills) do
          create_list :bill, 2, creator: user.partner, account: account
        end

        it 'populates bill count' do
          expect(subject.settings).to have_attributes(
            goal_count: 0,
            bill_count: 4,
            has_custom_rules: false
          )
        end
      end

      context 'user has a custom rule or category' do
        let!(:rule) { create :rule, account_ids: [account.id] }

        it 'populates has_custom_rules' do
          expect(subject.settings).to have_attributes(
            goal_count: 0,
            bill_count: 0,
            has_custom_rules: true
          )
        end
      end
    end

    describe 'funds_transfer' do
      context 'account has counterparties' do
        let!(:bill_w_bcp) do
          create :bill,
                 creator: user,
                 bill_counterparty:
                   create(:bill_counterparty, account: account, creator: user)
        end

        let!(:user_counterparty) do
          create :counterparty,
                 account: account,
                 creator: user,
                 bank_client: Vault::Client::TP_MISER_KEY
        end
        let!(:partner_counterparty) do
          create :counterparty,
                 account: account,
                 creator: user.partner,
                 bank_client: Vault::Client::TP_MISER_KEY
        end

        before do
          user_counterparty.external_keys.fbo.destroy_all
          partner_counterparty.external_keys.fbo.destroy_all
        end

        it 'only includes non-BCP in the count' do
          expect(subject.funds_transfer).to have_attributes(
            counterparty_count: 1,
            checks: [],
            ach: [],
            transfers: [],
            outstanding_partner_transfers: [],
            moved_partner_transfers: [],
            available_account_balance: 0,
            checks_total: 0,
            payments_total: 0,
            bank_hold_total: 0,
            total: 0
          )
        end
      end

      context 'account has outstanding checks' do
        let!(:paysomeone_cashed) do
          create :bill_payment,
                 context: PaySomeone::Query::BILL_CONTEXT,
                 account: account,
                 creator: user,
                 from: account,
                 tp_status: :sent,
                 send_date: Date.current,
                 transaction_appeared_at: Date.current,
                 bill_counterparty:
                   create(:bill_counterparty, account: account, creator: user)
        end

        let!(:paysomeone_uncashed) do
          create :bill_payment,
                 amount_in_cents: 90_000,
                 context: PaySomeone::Query::BILL_CONTEXT,
                 account: account,
                 creator: user,
                 from: account,
                 tp_status: :sent,
                 send_date: Date.current,
                 transaction_appeared_at: nil,
                 bill_counterparty:
                   create(:bill_counterparty, account: account, creator: user)
        end

        let!(:other_uncashed) do
          create :bill_payment,
                 context: :billpay,
                 account: account,
                 creator: user,
                 from: account,
                 tp_status: :sent,
                 send_date: Date.current,
                 transaction_appeared_at: 1.day.ago,
                 bill_counterparty:
                   create(:bill_counterparty, account: account, creator: user)
        end

        it 'only includes uncashed paysomeone checks' do
          expect(subject.funds_transfer).to have_attributes(
            counterparty_count: 0,
            checks: [paysomeone_uncashed],
            ach: [],
            transfers: [],
            outstanding_partner_transfers: [],
            moved_partner_transfers: [],
            available_account_balance: 0,
            checks_total: 90_000,
            payments_total: 0,
            bank_hold_total: 0,
            total: 0
          )
        end
      end

      context 'account has outstanding paysomeone transfers' do
        let!(:incomplete_paysomeone) do
          create :transfer,
                 process_on: 4.days.ago,
                 amount_in_cents: 100_000,
                 creator: user,
                 context: :paysomeone,
                 to: counterparty,
                 account: account,
                 from: account,
                 status: :pending,
                 transaction_appeared_at: nil
        end
        let!(:incomplete_partner_paysomeone) do
          create :transfer,
                 process_on: Date.current,
                 amount_in_cents: 100_000,
                 creator: user.partner,
                 context: :paysomeone,
                 to: counterparty,
                 account: account,
                 from: account,
                 status: :pending,
                 transaction_appeared_at: nil
        end
        let!(:completed_paysomeone) do
          create :transfer,
                 process_on: 5.days.ago,
                 amount_in_cents: 100_000,
                 creator: user,
                 context: :paysomeone,
                 to: counterparty,
                 account: account,
                 from: account,
                 status: :sent,
                 transaction_appeared_at: Date.current
        end
        let!(:other_transfer) do
          create :transfer,
                 process_on: 2.days.from_now,
                 amount_in_cents: 100_000,
                 creator: user,
                 context: :transfer,
                 to: counterparty,
                 account: account,
                 from: account,
                 status: :pending,
                 transaction_appeared_at: nil
        end

        before { counterparty.external_keys.fbo.destroy_all }

        it 'only includes incomplete paysomeone transfers the user created' do
          expect(subject.funds_transfer).to have_attributes(
            counterparty_count: 1,
            checks: [],
            ach: [incomplete_paysomeone, incomplete_partner_paysomeone],
            transfers: [other_transfer],
            outstanding_partner_transfers: [],
            moved_partner_transfers: [],
            available_account_balance: 0,
            checks_total: 0,
            payments_total: 200_000,
            bank_hold_total: 0,
            total: 0
          )
        end
      end

      context 'account has upcoming unprocessed transfers' do
        let!(:paysomeone_processed) do
          create :transfer,
                 process_on: 2.days.ago,
                 amount_in_cents: 100_000,
                 creator: user,
                 to: counterparty,
                 context: :paysomeone,
                 account: account,
                 from: account,
                 status: :pending,
                 transaction_appeared_at: nil
        end
        let!(:partner_processed) do
          create :transfer,
                 process_on: 2.days.ago,
                 amount_in_cents: 100_000,
                 creator: user.partner,
                 context: :transfer,
                 to: counterparty,
                 account: account,
                 from: account,
                 status: :pending,
                 transaction_appeared_at: nil
        end
        let!(:upcoming_unprocessed) do
          create :transfer,
                 process_on: 2.days.from_now,
                 amount_in_cents: 100_000,
                 creator: user,
                 context: :transfer,
                 to: counterparty,
                 account: account,
                 from: account,
                 status: :hold,
                 transaction_appeared_at: nil
        end
        let!(:upcoming_incoming_unprocessed) do
          create :transfer,
                 process_on: 2.days.from_now,
                 amount_in_cents: 100_000,
                 creator: user,
                 context: :transfer,
                 from: counterparty,
                 account: account,
                 to: account,
                 status: :hold,
                 transaction_appeared_at: nil
        end
        let!(:partner_upcoming_unprocessed) do
          create :transfer,
                 process_on: 2.days.from_now,
                 amount_in_cents: 100_000,
                 creator: user.partner,
                 context: :transfer,
                 to: counterparty,
                 account: account,
                 from: account,
                 status: :hold,
                 transaction_appeared_at: nil
        end
        let!(:will_process_today) do
          create :transfer,
                 process_on: Date.current,
                 amount_in_cents: 100_000,
                 creator: user,
                 context: :transfer,
                 to: counterparty,
                 account: account,
                 from: account,
                 status: :hold,
                 transaction_appeared_at: nil
        end
        before { counterparty.external_keys.fbo.destroy_all }

        it 'only includes unprocessed non-paysomeone transfers the user created' do
          expect(subject.funds_transfer).to have_attributes(
            counterparty_count: 1,
            checks: [],
            ach: [paysomeone_processed],
            transfers: [upcoming_unprocessed, upcoming_incoming_unprocessed],
            outstanding_partner_transfers: [partner_upcoming_unprocessed],
            moved_partner_transfers: [],
            available_account_balance: 0,
            checks_total: 0,
            payments_total: 100_000,
            bank_hold_total: 0,
            total: 0
          )
        end
      end

      context 'FBO account has moved partner transfers' do
        let!(:original_transfer) do
          create :transfer,
                 notes: 'original transfer',
                 process_on: 2.days.from_now,
                 amount_in_cents: 100_000,
                 creator: user.partner,
                 to:
                   create(
                     :counterparty,
                     creator: user,
                     account: account,
                     bank_client: Vault::Client::TP_MISER_KEY
                   ),
                 status: Transfer::CANCELED_STATUS,
                 canceled_by_user: true,
                 canceled_at: 1.day.ago,
                 context: :transfer,
                 account: account,
                 from: account,
                 transaction_appeared_at: nil
        end

        let!(:partner_moved_xfer) do
          create :transfer,
                 notes: 'partner_moved_xfer',
                 process_on: 2.days.from_now,
                 amount_in_cents: 100_000,
                 creator: user.partner,
                 to: create(:counterparty, creator: user.partner),
                 context: :transfer,
                 account: fbo_account,
                 from: fbo_account,
                 migrated_from: original_transfer,
                 status: :pending,
                 transaction_appeared_at: nil
        end

        let!(:partner_fbo_xfer) do
          create :transfer,
                 notes: 'fbo transfer',
                 process_on: 2.days.from_now,
                 amount_in_cents: 100_000,
                 creator: user.partner,
                 to: create(:counterparty, creator: user.partner),
                 context: :transfer,
                 account: fbo_account,
                 migrated_from: nil,
                 from: fbo_account,
                 status: :pending,
                 transaction_appeared_at: nil
        end

        before { counterparty.external_keys.fbo.destroy_all }

        it 'only includes partner transfers that have been moved to the new account' do
          expect(subject.funds_transfer).to have_attributes(
            counterparty_count: 2,
            checks: [],
            ach: [],
            transfers: [],
            outstanding_partner_transfers: [],
            moved_partner_transfers: [partner_moved_xfer],
            available_account_balance: 0,
            checks_total: 0,
            payments_total: 0,
            bank_hold_total: 0,
            total: 0
          )
        end
      end

      context 'when carrying a balance' do
        before { account.update!(last_available_balance: 100_000) }
        let!(:paysomeone_uncashed) do
          create :bill_payment,
                 amount_in_cents: 20_000,
                 context: PaySomeone::Query::BILL_CONTEXT,
                 account: account,
                 creator: user,
                 from: account,
                 tp_status: :sent,
                 send_date: 1.day.ago,
                 transaction_appeared_at: nil,
                 bill_counterparty:
                   create(:bill_counterparty, account: account, creator: user)
        end
        let!(:incomplete_paysomeone) do
          create :transfer,
                 amount_in_cents: 10_000,
                 creator: user.partner,
                 context: :paysomeone,
                 to: counterparty,
                 account: account,
                 from: account,
                 process_on: Date.current,
                 status: :sent,
                 transaction_appeared_at: nil
        end
        let!(:on_hold) do
          create :transfer,
                 amount_in_cents: 200,
                 creator: user,
                 to: account,
                 account: account,
                 from: counterparty,
                 status: :pending,
                 process_on: 1.day.ago,
                 transaction_appeared_at: nil
        end

        before { counterparty.external_keys.fbo.destroy_all }

        it 'presents balance correctly' do
          expect(subject.funds_transfer).to have_attributes(
            counterparty_count: 1,
            checks: [paysomeone_uncashed],
            ach: [incomplete_paysomeone],
            transfers: [],
            outstanding_partner_transfers: [],
            moved_partner_transfers: [],
            available_account_balance: 100_000,
            checks_total: 20_000,
            payments_total: 10_000,
            bank_hold_total: 200,
            total: 70_000
          )
        end
      end
    end
  end
end

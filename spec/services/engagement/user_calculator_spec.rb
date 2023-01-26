require 'rails_helper'

RSpec.describe Engagement::UserCalculator do
  let_it_be(:user) { create :user, :with_partner, :with_account }
  let_it_be(:account) { user.accounts.first }
  let_it_be(:partner) { user.partners.first }
  let_it_be(:user_card) { create :card, user: user, account: account }
  let_it_be(:partner_card) { create :card, user: partner, account: account }

  subject { described_class.new(user: user) }

  describe '#update_profile' do
    let(:fake_balances) do
      instance_double(
        'Accounts::BalancePresenter',
        bill_reserve_balance: 123_45
      )
    end
    before do
      allow_any_instance_of(Account).to receive(:balances).and_return(
        fake_balances
      )
    end

    it 'creates a new engagement profile for the user' do
      expect { subject.update_profile }.to change {
          user.reload.engagement_profile
        }
        .from(nil)
        .to(
          an_object_having_attributes(
            card_decline_percent: 0,
            dd_tx_30_day_count: 0,
            first_vip_interest_paid_at: nil,
            current_bill_reserve_balance: 12_345,
            monthly_avg_card_spend: 0,
            monthly_avg_tx_count: 0,
            sent_wire_count: 0,
            spend_from_tx_count: 0,
            support_comment_30_day_count: 0,
            total_goal_balance: 0
          )
        )
    end

    context 'profile exists' do
      let(:vip_interest_timestamp) { 2.days.ago.beginning_of_day }
      let!(:existing_record) do
        create :engagement_profile,
               source: user,
               first_vip_interest_paid_at: vip_interest_timestamp,
               current_bill_reserve_balance: 54_321
      end
      it 'updates existing engagement profile for the user' do
        expect { subject.update_profile }.to_not(
          change { EngagementProfile.count }
        )

        expect(existing_record.reload).to have_attributes(
          card_decline_percent: 0,
          dd_tx_30_day_count: 0,
          first_vip_interest_paid_at: vip_interest_timestamp,
          current_bill_reserve_balance: 12_345,
          monthly_avg_card_spend: 0,
          monthly_avg_tx_count: 0,
          sent_wire_count: 0,
          spend_from_tx_count: 0,
          support_comment_30_day_count: 0,
          total_goal_balance: 0
        )
      end
    end
  end

  describe '#card_decline_percent' do
    context 'for a user with no transactions or valid declines' do
      let!(:invalid_decline) do
        create :card_event,
               card: user_card,
               decline_reason: 'Transaction Not Permitted',
               merchant: create(:merchant, name: 'CASH APP*BOB DYLAN')
      end
      it 'returns 0' do
        expect(subject.card_decline_percent).to eq 0
      end
    end

    context 'for a user with transactions, but no valid declines' do
      let!(:invalid_decline) do
        create :card_event,
               card: user_card,
               decline_reason: 'Transaction Not Permitted',
               merchant: create(:merchant, name: 'CASH APP*BOB DYLAN')
      end
      let!(:card_txes) do
        create_list :tran,
                    2,
                    :posted_card,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -2_00
      end
      let!(:partner_card_txes) do
        create_list :tran,
                    1,
                    :posted_card,
                    owner: partner,
                    card: partner_card,
                    account: account,
                    amount_in_cents: -7_21
      end
      let!(:other_txes) do
        create_list :tran, 2, amount_in_cents: 3, account: account
      end

      it 'returns 0' do
        expect(subject.card_decline_percent).to eq 0
      end
    end

    context 'for a user with transactions and declines' do
      let!(:valid_decline) do
        create :card_event,
               card: user_card,
               decline_reason: 'NSF',
               merchant: create(:merchant, name: 'Hannaford')
      end
      let!(:invalid_decline) do
        create :card_event,
               card: user_card,
               decline_reason: 'Transaction Not Permitted',
               merchant: create(:merchant, name: 'CASH APP*BOB DYLAN')
      end
      let!(:card_txes) do
        create_list :tran,
                    2,
                    :posted_card,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -2_00
      end
      let!(:partner_card_txes) do
        create_list :tran,
                    2,
                    :posted_card,
                    owner: partner,
                    card: partner_card,
                    account: account,
                    amount_in_cents: -7_21
      end
      let!(:other_txes) do
        create_list :tran, 2, amount_in_cents: 3, account: account
      end

      it 'returns the decline percent' do
        expect(subject.card_decline_percent).to eq 50
      end
    end

    context 'for a user with more transactions than declines' do
      let!(:valid_declines) do
        create_list :card_event,
                    2,
                    card: user_card,
                    decline_reason: 'NSF',
                    merchant: create(:merchant, name: 'Hannaford')
      end
      let!(:card_txes) do
        create_list :tran,
                    1,
                    :posted_card,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -2_00
      end

      it 'returns the correct decline percent' do
        expect(subject.card_decline_percent).to eq 200
      end
    end
  end

  describe '#first_vip_interest_paid_at' do
    context 'user was never a veep' do
      let!(:ia) do
        create :internal_adjustment,
               :interest,
               to: account,
               processing_completed_at: Time.current.beginning_of_minute,
               subcode: nil
      end

      it 'is nil' do
        expect(subject.first_vip_interest_paid_at).to be nil
      end
    end

    context 'user just became a veep this month' do
      let!(:ia) do
        create :internal_adjustment,
               :interest,
               to: account,
               processing_completed_at: Time.current.beginning_of_minute,
               subcode: 'vip'
      end

      context 'interest got paid this month' do
        it 'returns the earliest VIP interest timestamp' do
          expect(subject.first_vip_interest_paid_at).to eq(
            ia.processing_completed_at
          )
        end
      end
    end

    context 'user is a longtime veep' do
      let!(:ias) do
        6.times.map do |n|
          create :internal_adjustment,
                 :interest,
                 to: account,
                 processing_completed_at: (n + 1).months.ago,
                 subcode: 'vip'
        end
      end

      it 'returns the first interest TX they were paid at the DD tier' do
        expect(subject.first_vip_interest_paid_at.beginning_of_minute).to eq(
          6.months.ago.beginning_of_minute
        )
      end
    end
  end

  describe '#bill_reserve_balance' do
    let(:fake_balances) do
      instance_double(
        'Accounts::BalancePresenter',
        bill_reserve_balance: 123_45
      )
    end

    it 'delegates to account balances' do
      allow_any_instance_of(Account).to receive(:balances).and_return(
        fake_balances
      )

      expect(subject.bill_reserve_balance).to eq fake_balances
           .bill_reserve_balance
    end

    context 'multiple accounts' do
      let!(:other_account) { create :account, owners: [user] }

      it 'sum bill reserve balances' do
        allow_any_instance_of(Account).to receive(:balances).and_return(
          fake_balances
        )
        expect(fake_balances).to receive(:bill_reserve_balance).and_return(
          123,
          321
        )

        expect(subject.bill_reserve_balance).to eq 444
      end
    end
  end

  describe '#sent_wire_count' do
    context 'for a user with no transfers' do
      it 'returns 0' do
        expect(subject.sent_wire_count).to eq 0
      end
    end

    context 'for a user with incompleted wire transfers' do
      let!(:wire) do
        create :transfer,
               :wire,
               :paysomeone,
               amount_in_cents: 25_00,
               notes: 'simons mom is a wonderful lady',
               creator: user,
               from: account,
               to: create(:counterparty, :wire, creator: user)
      end

      it 'returns 0' do
        expect(subject.sent_wire_count).to eq 0
      end
    end

    context 'for a user with a completed wire transfer' do
      let!(:wire) do
        create :transfer,
               :wire,
               :paysomeone,
               status: 'sent',
               amount_in_cents: 25_00,
               notes: 'several pairs of gold slippers',
               creator: user,
               from: account,
               transaction_appeared_at: Time.current,
               to: create(:counterparty, :wire, creator: user)
      end

      it 'returns 1' do
        expect(subject.sent_wire_count).to eq 1
      end
    end
  end

  describe '#dd_tx_30_day_count' do
    context 'for a user with no transactions' do
      it 'returns 0' do
        expect(subject.dd_tx_30_day_count).to eq 0
      end
    end

    context 'for a user with transactions this month' do
      let!(:card_txes) do
        create_list :tran,
                    2,
                    :posted_card,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -2_00
      end
      let!(:partner_card_txes) do
        create_list :tran,
                    1,
                    :posted_card,
                    owner: partner,
                    card: partner_card,
                    account: account,
                    amount_in_cents: -7_21
      end
      let!(:other_txes) do
        create_list :tran, 2, amount_in_cents: 3, account: account
      end
      let!(:prev_dd_tx) do
        create :tran,
               amount_in_cents: 300_00,
               direct_deposit: true,
               bank_timestamp: 31.days.ago,
               account: account
      end
      let!(:dd_tx) do
        create :tran,
               amount_in_cents: 350_00,
               direct_deposit: true,
               bank_timestamp: 1.day.ago,
               account: account
      end

      it 'returns count of DD txes in past 30 days' do
        expect(subject.dd_tx_30_day_count).to eq 1
      end
    end
  end

  describe '#monthly_tagged_tx_volume' do
    context 'for a user with no transactions' do
      it 'returns 0' do
        expect(subject.monthly_tagged_tx_volume).to eq 0
      end
    end

    context 'for a user with transactions this month' do
      let(:bill) do
        create :bill, :skip_payment_creation, account: account, creator: user
      end
      let(:flex_bill) do
        create :bill, reserve_mode: 'manual', account: account, creator: user
      end
      let!(:other_txes) do
        create_list :tran, 2, amount_in_cents: 30_00, account: account
      end
      let!(:old_goal_tagged_txes) do
        create_list :tran,
                    1,
                    amount_in_cents: 80_00,
                    occurred_at: 7.months.ago,
                    subaccount: create(:goal, creator: user, account: account),
                    account: account
      end
      let!(:goal_tagged_txes) do
        create_list :tran,
                    2,
                    amount_in_cents: 50_00,
                    subaccount: create(:goal, creator: user, account: account),
                    account: account
      end
      let!(:bp_tagged_txes) do
        create_list :tran,
                    1,
                    amount_in_cents: 5_00,
                    bill_payment:
                      create(
                        :bill_payment,
                        bill: bill,
                        account: account,
                        creator: user
                      ),
                    account: account
      end
      let!(:reserve_tagged_txes) do
        create_list :tran,
                    1,
                    amount_in_cents: 9_00,
                    subaccount: flex_bill.bill_reserve,
                    account: account
      end

      it 'returns this months tagged transaction count' do
        expect(subject.monthly_tagged_tx_volume).to eq 4
      end
    end
  end

  describe '#monthly_avg_card_volume' do
    context 'for a user with no transactions' do
      it 'returns 0' do
        expect(subject.monthly_avg_card_volume).to eq 0
      end
    end

    context 'for a user with transactions this month' do
      let!(:card_txes) do
        create_list :tran,
                    2,
                    :posted_card,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -4_00
      end
      let!(:partner_card_txes) do
        create_list :tran,
                    1,
                    :posted_card,
                    owner: partner,
                    card: partner_card,
                    account: account,
                    amount_in_cents: -7_21
      end
      let!(:other_txes) do
        create_list :tran, 2, amount_in_cents: 3, account: account
      end

      it 'returns this months spend divided by months account has been open' do
        expect(subject.monthly_avg_card_volume).to eq 2
      end
    end

    context 'for a user with transactions over several months' do
      before { account.update!(created_at: 12.months.ago) }

      let!(:old_tx_7mos) do
        create :tran,
               :posted_card,
               bank_timestamp: 7.months.ago,
               owner: user,
               card: user_card,
               account: account,
               amount_in_cents: -20_00
      end
      let!(:old_tx_6mos) do
        create :tran,
               :posted_card,
               bank_timestamp: 6.months.ago.end_of_day,
               owner: user,
               card: user_card,
               account: account,
               amount_in_cents: -10_00
      end
      let!(:old_txes_5mos) do
        create_list :tran,
                    2,
                    :posted_card,
                    bank_timestamp: 5.months.ago,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -3_00
      end
      let!(:old_txes_3mos) do
        create_list :tran,
                    1,
                    :posted_card,
                    bank_timestamp: 3.months.ago,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -100_00
      end
      let!(:old_txes_2mos) do
        create_list :tran,
                    2,
                    :posted_card,
                    bank_timestamp: 4.months.ago,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -22_00
      end
      let!(:txes_1mos) do
        create :tran,
               :posted_card,
               bank_timestamp: 1.month.ago,
               owner: user,
               card: user_card,
               account: account,
               amount_in_cents: -44_00
      end
      let!(:tx_this_month) do
        create :tran,
               :posted_card,
               bank_timestamp: Date.current,
               owner: user,
               card: user_card,
               account: account,
               amount_in_cents: -6_00
      end

      it 'looks at the last 6 months of history to calculate average' do
        # (1 + 2 + 1 + 2 + 1 + 1)/6 = 1.3333
        expect(subject.monthly_avg_card_volume).to eq 1.33
      end
    end
  end

  describe '#monthly_avg_card_spend' do
    context 'for a user with no transactions' do
      it 'returns 0' do
        expect(subject.monthly_avg_card_spend).to eq 0
      end
    end

    context 'for a user with transactions this month' do
      let!(:card_txes) do
        create_list :tran,
                    2,
                    :posted_card,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -4_00
      end
      let!(:partner_card_txes) do
        create_list :tran,
                    1,
                    :posted_card,
                    owner: partner,
                    card: partner_card,
                    account: account,
                    amount_in_cents: -7_21
      end
      let!(:other_txes) do
        create_list :tran, 2, amount_in_cents: 3, account: account
      end

      it 'returns this months spend divided by max of past 6 months or months account has been open' do
        expect(subject.monthly_avg_card_spend).to eq 8_00
      end
    end

    context 'for a user with transactions over several months' do
      before { account.update!(created_at: 12.months.ago) }

      let!(:old_tx_7mos) do
        create :tran,
               :posted_card,
               bank_timestamp: 7.months.ago,
               owner: user,
               card: user_card,
               account: account,
               amount_in_cents: -20_00
      end
      let!(:old_tx_6mos) do
        create :tran,
               :posted_card,
               bank_timestamp: 6.months.ago.end_of_day,
               owner: user,
               card: user_card,
               account: account,
               amount_in_cents: -10_00
      end
      let!(:old_txes_5mos) do
        create_list :tran,
                    2,
                    :posted_card,
                    bank_timestamp: 5.months.ago,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -6_00
      end
      let!(:old_txes_3mos) do
        create_list :tran,
                    2,
                    :posted_card,
                    bank_timestamp: 3.months.ago,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -100_00
      end
      let!(:old_txes_2mos) do
        create_list :tran,
                    1,
                    :posted_card,
                    bank_timestamp: 4.months.ago,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -88_00
      end
      let!(:txes_1mos) do
        create :tran,
               :posted_card,
               bank_timestamp: 1.month.ago,
               owner: user,
               card: user_card,
               account: account,
               amount_in_cents: -44_00
      end
      let!(:tx_this_month) do
        create :tran,
               :posted_card,
               bank_timestamp: Date.current,
               owner: user,
               card: user_card,
               account: account,
               amount_in_cents: -6_00
      end

      it 'looks at the last 6 months of history to calculate average' do
        # (10_00 + (2 * 6_00) + (2 * 100_00) + 88_00 + 44_00 + 6_00) / 6 => 60_00
        expect(subject.monthly_avg_card_spend).to eq 60_00
      end
    end
  end

  describe '#support_comment_30_day_count' do
    context 'user has sent no messages' do
      it 'returns 0' do
        expect(subject.support_comment_30_day_count).to eq 0
      end
    end

    context 'user has sent user-to-user messages' do
      let!(:convo) do
        create(
          :conversation,
          subject: 'Meep morp',
          code: Conversation::GENERAL_CODE,
          users: [user, partner]
        ).tap do |convo|
          create_list :comment,
                      3,
                      conversation: convo,
                      creator: user,
                      body: 'hi'
          create :comment,
                 conversation: convo,
                 creator: partner,
                 body: 'omg what'
        end
      end

      it 'returns 0' do
        expect(subject.support_comment_30_day_count).to eq 0
      end
    end

    context 'user has sent concierge a few messages in the past month and earlier' do
      let!(:convo) do
        create(
          :conversation,
          subject: 'Meep morp',
          code: Conversation::SUPPORT_CODE,
          users: [user]
        ).tap do |convo|
          create_list :comment,
                      1,
                      conversation: convo,
                      creator: user,
                      created_at: 2.months.ago,
                      body: 'old comments'
          create_list :comment,
                      2,
                      conversation: convo,
                      creator: user,
                      body: 'hi again frendo'
        end
      end

      it 'returns the count of comments within the past 30 days' do
        expect(subject.support_comment_30_day_count).to eq 2
      end
    end
  end
end

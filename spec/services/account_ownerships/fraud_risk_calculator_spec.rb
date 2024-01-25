require 'rails_helper'

RSpec.describe AccountOwnerships::FraudRiskCalculator do
  let(:user) { create :user }
  let(:partner) { create :user }
  let(:joint_account) { create :account, :joint, owners: [user, partner] }
  let(:personal_account) { create :account, :individual, owners: [user] }
  let(:user_joint_card) { create :card, account: joint_account, user: user }
  let(:partner_joint_card) do
    create :card, account: joint_account, user: partner
  end
  let(:user_personal_card) do
    create :card, account: personal_account, user: user
  end

  subject { described_class.new(user: user, account: joint_account) }

  describe '#averages' do
    it 'returns the average fraud risk score for predefined limits' do
      expect(subject.averages).to eq(
        tx_risk_last_1: nil,
        tx_risk_last_5: nil,
        tx_risk_last_10: nil,
        tx_risk_last_20: nil
      )
    end

    context 'with limited TX history' do
      let!(:user_card_tx) do
        create :tran,
               :pending_card,
               occurred_at: 1.day.ago,
               account: joint_account,
               card: user_joint_card,
               amount_in_cents: 1000,
               fraud_risk_score: 10
      end
      let!(:user_card_tx_2) do
        create :tran,
               :pending_card,
               occurred_at: 2.days.ago,
               account: joint_account,
               card: user_joint_card,
               amount_in_cents: 1000,
               fraud_risk_score: 20
      end
      let!(:more_user_card_txes) do
        create_list :tran,
                    4,
                    :pending_card,
                    occurred_at: 3.days.ago,
                    account: joint_account,
                    card: user_joint_card,
                    amount_in_cents: 1000,
                    fraud_risk_score: 30
      end
      let!(:personal_card_tx) do
        create :tran,
               :pending_card,
               occurred_at: 2.days.ago,
               account: personal_account,
               card: user_personal_card,
               amount_in_cents: 1000,
               fraud_risk_score: 99
      end

      it 'returns the average fraud risk score for predefined limits' do
        expect(subject.averages).to eq(
          tx_risk_last_1: 10,
          # 10 + 20 + 30 + 30 + 30 / 5 = 24
          tx_risk_last_5: 24,
          tx_risk_last_10: nil,
          tx_risk_last_20: nil
        )
      end
    end

    context 'with a long and storied TX history' do
      let!(:first_user_card_txes) do
        create_list :tran,
                    10,
                    :pending_card,
                    occurred_at: 1.day.ago,
                    account: joint_account,
                    card: user_joint_card,
                    amount_in_cents: 1000,
                    fraud_risk_score: 10
      end
      let!(:second_user_card_txes) do
        create_list :tran,
                    5,
                    :pending_card,
                    occurred_at: 2.days.ago,
                    account: joint_account,
                    card: user_joint_card,
                    amount_in_cents: 1000,
                    fraud_risk_score: 20
      end
      let!(:third_user_card_txes) do
        create_list :tran,
                    10,
                    :pending_card,
                    occurred_at: 3.days.ago,
                    account: joint_account,
                    card: user_joint_card,
                    amount_in_cents: 1000,
                    fraud_risk_score: 50
      end

      it 'returns the average fraud risk score for predefined limits' do
        expect(subject.averages).to eq(
          # (1 * 10) / 1 = 10
          tx_risk_last_1: 10,
          # (5 * 10) / 5 = 10
          tx_risk_last_5: 10,
          # (10 * 10) / 10 = 10
          tx_risk_last_10: 10,
          # (10 * 10) + (5 * 20) + (5 * 50) / 20 = 22.5 -> round to 23
          tx_risk_last_20: 23
        )
      end
    end
  end

  describe '#calculate' do
    context 'with no TXes for this user + account' do
      let!(:partner_card_tx) do
        create :tran,
               :pending_card,
               account: joint_account,
               card: partner_joint_card,
               amount_in_cents: 1000,
               fraud_risk_score: 10
      end
      let!(:personal_card_tx) do
        create :tran,
               :pending_card,
               account: personal_account,
               card: user_personal_card,
               amount_in_cents: 1000,
               fraud_risk_score: 10
      end

      it 'returns zilch' do
        expect(subject.calculate).to eq 0
      end
    end

    context 'with TXes for this user + account' do
      let!(:user_card_tx) do
        create :tran,
               :pending_card,
               account: joint_account,
               card: user_joint_card,
               amount_in_cents: 1000,
               fraud_risk_score: 10
      end
      let!(:personal_card_tx) do
        create :tran,
               :pending_card,
               account: personal_account,
               card: user_personal_card,
               amount_in_cents: 1000,
               fraud_risk_score: 99
      end

      it 'returns the average fraud risk score' do
        expect(subject.calculate).to eq 10
      end

      context 'with more TXes than the limit' do
        let!(:more_user_card_txes) do
          create_list :tran,
                      3,
                      :pending_card,
                      account: joint_account,
                      card: user_joint_card,
                      amount_in_cents: 1000,
                      fraud_risk_score: 20
        end

        it 'returns the average fraud risk score' do
          expect(subject.calculate(tx_limit: 2)).to eq 15
        end
      end
    end
  end
end

require 'rails_helper'

RSpec.describe Transactions::Via do
  let_it_be(:user) { create :user, :with_partner, :with_account }
  let_it_be(:account) do
    user.accounts.first.tap { |a| a.update(zeta_pay_eligible: true) }
  end
  let_it_be(:user_card) { create :card, account: account, user: user }
  let_it_be(:user_virtual_card) do
    create :card, :virtual, account: account, user: user
  end
  let_it_be(:partner_card) do
    create :card, account: account, user: user.onboarding_partner
  end

  subject { described_class.new(user: user, tran: tran) }

  # the "Via" line is information about what caused this transaction to exist. Its one of transfer, check deposit, or a card.

  # if tx has a check deposit
  # show "See check deposit"
  # if tx is flagged as having been from an internal adjustment (check w/ API team to find out this field name)
  # dont show the Via line at all. Its from us charging them a fee, or interest payment or something and they dont have access to the transfer.

  describe '#present' do
    context 'card' do
      context 'users own physical card' do
        let(:tran) do
          create :tran, :pending_card, account: account, card: user_card
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: "#{user.first_name.possessive} card",
            id: user_card.id,
            type: Tran::CARD_TYPE,
            user_has_access: true
          )
        end
      end

      context 'users own virtual card' do
        let(:tran) do
          create :tran, :posted_card, account: account, card: user_virtual_card
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: "#{user.first_name.possessive} virtual card",
            id: user_virtual_card.id,
            type: Tran::CARD_TYPE,
            user_has_access: true
          )
        end
      end

      context 'partners card' do
        let(:tran) do
          create :tran, :pending_card, account: account, card: partner_card
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: "#{partner_card.user.first_name.possessive} card",
            id: partner_card.id,
            type: Tran::CARD_TYPE,
            user_has_access: false
          )
        end
      end
    end

    context 'transfers' do
      context 'bill payment transfer' do
        let(:bill) do
          create :bill, :autopay, :skip_payment_creation, creator: user
        end
        let(:bill_payment) { create(:bill_payment, bill: bill, payable: true) }
        let(:tran) do
          create :tran,
                 bill_payment_id: bill_payment.id,
                 transfer:
                   create(
                     :transfer,
                     :ach_debit,
                     account: account,
                     source: bill_payment
                   )
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'Monthly ACH payment',
            id: tran.transfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: true
          )
        end
      end

      context 'one-time transfer' do
        let(:tran) do
          create :tran,
                 transfer: create(:transfer, :ach_debit, account: account)
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'See onetime transfer',
            id: tran.transfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: true
          )
        end
      end

      context 'recurring transfer' do
        let(:tran) do
          create :tran,
                 transfer: create(:transfer, :recurring, account: account)
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'See monthly transfer',
            id: tran.transfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: true
          )
        end
      end

      context 'paycheck automation transfer' do
        let(:automation) { create(:automation) }
        let(:rule) { create :automation_rule, automation: automation }
        let(:automation_instance) do
          create :automation_instance,
                 automation: automation,
                 automation_rule: rule
        end
        let(:tran) do
          create :tran,
                 transfer:
                   create(
                     :transfer,
                     account: account,
                     source: automation_instance
                   )
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'Paycheck Automation',
            id: automation_instance.id,
            type: Tran::PAYDAY_TYPE,
            user_has_access: true
          )
        end
      end

      context 'ACH payment' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(:transfer, :paysomeone, :ach_credit, account: account)
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'See ACH payment',
            id: tran.transfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: true
          )
        end
      end

      context 'Zeta Pay payment' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(
                     :transfer,
                     :zeta_pay,
                     account: account,
                     to: create(:account, :zeta_pay_eligible)
                   )
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'Zeta Pay',
            id: tran.transfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: true
          )
        end
      end

      context 'Astra transfer' do
        let(:tran) do
          create :tran, transfer: create(:transfer, :astra, account: account)
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'See one-time ⚡️ transfer',
            id: tran.transfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: true
          )
        end
      end

      context 'Wire payment' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(:transfer, :paysomeone, :wire, account: account)
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'See wire payment',
            id: tran.transfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: true
          )
        end
      end

      context 'Check payment' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(:transfer, :paysomeone, :check, account: account)
        end

        it 'returns the expected result' do
          expect(subject.present).to eq(
            name: 'See check payment',
            id: tran.transfer.id,
            type: Tran::TRANSFER_TYPE,
            user_has_access: true
          )
        end
      end

      context 'fee' do
        let(:tran) do
          create :tran, transfer: create(:transfer, :fee, account: account)
        end

        it 'is nil' do
          expect(subject.present).to be nil
        end
      end

      context 'interest' do
        let(:tran) { create :tran, interest: true }

        it 'is nil' do
          expect(subject.present).to be nil
        end
      end
    end

    context 'check deposit' do
      let(:tran) do
        create :tran,
               check_deposit:
                 create(:check_deposit, creator: user, account: account)
      end

      it 'returns the expected result' do
        expect(subject.present).to eq(
          id: tran.check_deposit_id,
          name: 'See check',
          type: 'check_deposit',
          user_has_access: true
        )
      end
    end
  end
end

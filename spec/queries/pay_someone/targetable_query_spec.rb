require 'rails_helper'

RSpec.describe PaySomeone::TargetableQuery do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:partner_account) do
    create(:account, :individual, zeta_pay_eligible: true, owners: [partner])
  end
  let!(:ineligible_partner_account) do
    create(:account, :individual, zeta_pay_eligible: false, owners: [partner])
  end
  let(:payment_method) { 'ach' }

  subject { described_class.new(user: user, payment_method: payment_method) }

  describe '#results' do
    context 'with no data' do
      let(:counterparty) { nil }

      it 'returns the expected object' do
        expect(subject.results).to eq []
      end
    end

    context 'with partner and user counterparties' do
      let!(:paysomeone_ach) do
        create(
          :counterparty,
          creator: user,
          context: 'paysomeone',
          payment_method: :ach
        )
      end
      let!(:paysomeone_wire) do
        create(
          :counterparty,
          creator: user,
          context: 'paysomeone',
          payment_method: :wire
        )
      end
      let!(:paysomeone_check) do
        create(
          :counterparty,
          creator: user,
          context: 'paysomeone',
          payment_method: :check
        )
      end
      let!(:transfer_cp) do
        create(
          :counterparty,
          creator: user,
          context: 'transfer',
          payment_method: :ach
        )
      end
      let!(:partner_cp1) do
        create(
          :counterparty,
          creator: partner,
          context: 'paysomeone',
          payment_method: :ach
        )
      end
      context 'ach context' do
        let(:payment_method) { 'ach' }
        it 'returns the specified users counterparties' do
          expect(subject.results).to contain_exactly(paysomeone_ach)
        end
      end
      context 'wire context' do
        let(:payment_method) { 'wire' }
        it 'returns the specified users counterparties' do
          expect(subject.results).to contain_exactly(paysomeone_wire)
        end
      end
      context 'check context' do
        let(:payment_method) { 'check' }
        it 'returns the specified users counterparties' do
          expect(subject.results).to contain_exactly(paysomeone_check)
        end
      end
      context 'zetapay context' do
        let(:payment_method) { 'zetapay' }
        it 'returns a fake counterparty per zeta-pay-enabled partner account' do
          expect(subject.results).to contain_exactly(
            Counterparties::ZetaPayAccountPresenter.new(
              account: partner_account
            )
          )
        end
      end
    end
  end
end

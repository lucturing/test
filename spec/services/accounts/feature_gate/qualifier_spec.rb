require 'rails_helper'

RSpec.describe Accounts::FeatureGate::Qualifier do
  let(:bank) { create :bank, **bank_level_features }
  let(:account) do
    create :account, bank: bank, enabled_bank_features: account_level_features
  end
  let(:account_level_features) { [] }
  let(:qualifier) do
    ->(feature) do
      {
        physical_cards: Accounts::FeatureGate::PhysicalCards,
        virtual_cards: Accounts::FeatureGate::VirtualCards,
        wires: Accounts::FeatureGate::Wires,
        mrdc: Accounts::FeatureGate::MobileRemoteDepositCapture,
        billpay_check: Accounts::FeatureGate::BillpayCheck,
        billpay_ach: Accounts::FeatureGate::BillpayAch
      }[
        feature.to_sym
      ]
    end
  end

  subject { described_class.new(account: account) }

  describe '#qualified?' do
    %w[
      physical_cards
      virtual_cards
      wires
      mrdc
      billpay_check
      billpay_ach
    ].each do |feature|
      context "#{feature} feature enabled for bank" do
        let(:bank_level_features) do
          {
            physical_cards: true,
            virtual_cards: true,
            wires: true,
            mrdc: true,
            billpay_check: true,
            billpay_ach: true
          }
        end

        it 'uses the correct qualifier' do
          expect(qualifier[feature]).to receive(:new)
            .with(account: account)
            .and_return(
              instance_double(qualifier[feature].name, qualified?: true)
            )
          subject.qualified?(feature)
        end

        context 'feature not enabled for bank' do
          let(:bank_level_features) do
            {
              physical_cards: false,
              virtual_cards: false,
              wires: false,
              mrdc: false,
              billpay_check: false,
              billpay_ach: false
            }
          end

          it 'returns false' do
            expect(subject.qualified?(feature)).to be false
          end
        end
      end
    end
  end
end

require 'rails_helper'

RSpec.describe Accounts::FeatureGate::CheckIssue do
  let(:account) { create :account, bank: bank }

  subject { described_class.new(account: account) }

  describe '#qualified' do
    context 'when bank does not support feature' do
      let(:bank) { create :bank, check_issue: false }
      it 'is false' do
        expect(subject.qualified?).to be false
      end
    end

    context 'when bank supports feature' do
      let(:bank) { create :bank, check_issue: true }

      context 'no attestation' do
        it 'is false' do
          expect(subject.qualified?).to be false
        end
      end

      context 'attestation' do
        before do
          account.users.first.profile.update!(
            dec_2021_attestation_at: Time.current
          )
        end

        it 'is true' do
          expect(subject.qualified?).to be true
        end
      end
    end
  end
end

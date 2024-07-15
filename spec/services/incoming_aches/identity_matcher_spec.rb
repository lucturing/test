require 'rails_helper'

RSpec.describe IncomingAches::IdentityMatcher do
  let(:account) { create(:account) }
  let(:user) { account.owners.first }
  let(:partner) { account.owners.last }
  let(:record_name) { user.legal_name }
  let(:record) { build(:incoming_ach_datum, account:, name: record_name) }

  let(:subject) { described_class.new(record:) }

  before do
    partner.update(legal_first_name: 'NO', last_name: 'MATCH')
  end

  describe '#process' do
    before do
      user.update(legal_first_name: 'Johnathan', last_name: 'Dofagang')
    end
    let(:record_name) { 'Johnathan Dofag' }

    it 'updates the record with the overall score' do
      expect(record.confidence_scores).to eq({})
      expect(record.risk_score).to be_nil
      subject.process
      expect(record.reload.confidence_scores).to eq subject.scores.map(&:stringify_keys)
      expect(record.risk_score).to eq 'verified'
    end
  end

  describe 'scoring' do
    context 'for a good matching name' do
      before do
        user.update(legal_first_name: 'Johnathan', last_name: 'Dofagang')
      end
      let(:record_name) { 'Johnathan Dofag' }

      it 'sets scores for the account owners' do
        expect(subject.scores).to eq(
          [{
            id: user.id,
            first_name: 100,
            last_name: 100,
            inverse_first_name: 100,
            inverse_last_name: 0,
            total: 300
          },
           {
             id: partner.id,
             first_name: 0,
             last_name: 0,
             inverse_first_name: 0,
             inverse_last_name: 0,
             total: 0
           }]
        )
      end

      it 'gives the expected result score' do
        expect(subject.overall_score).to eq 'verified'
      end
    end

    context 'for a bad matching name' do
      let(:record_name) { 'Daniel Doe III' }

      it 'sets scores for the account owners' do
        expect(subject.scores).to eq(
          [{
            id: user.id,
            first_name: 0,
            last_name: 0,
            inverse_first_name: 0,
            inverse_last_name: 0,
            total: 0
          },
           {
             id: partner.id,
             first_name: 0,
             last_name: 0,
             inverse_first_name: 0,
             inverse_last_name: 0,
             total: 0
           }]
        )
      end

      it 'gives the expected result score' do
        expect(subject.overall_score).to eq 'danger'
      end
    end

    context 'for a mostly matching name' do
      before do
        user.update(legal_first_name: 'Johnathan', last_name: 'Dofagangle')
      end
      let(:record_name) { 'JOHDOFAGANGLE' }

      it 'sets scores for the account owners' do
        expect(subject.scores).to eq(
          [{
            id: user.id,
            first_name: 0,
            last_name: 100,
            inverse_first_name: 0,
            inverse_last_name: 100,
            total: 200
          },
           {
             id: partner.id,
             first_name: 0,
             last_name: 0,
             inverse_first_name: 0,
             inverse_last_name: 0,
             total: 0
           }]
        )
      end

      it 'gives the expected result score' do
        expect(subject.overall_score).to eq 'warning'
      end
    end

    context 'for a kinda matching name' do
      before do
        user.update(legal_first_name: 'Johnathan', last_name: 'Dofagangle')
      end
      let(:record_name) { '   JOHN,Dofagangle A' }

      it 'sets scores for the account owners' do
        expect(subject.scores).to eq(
          [{
            id: user.id,
            first_name: 100,
            last_name: 100,
            inverse_first_name: 50,
            inverse_last_name: 100,
            total: 350
          },
           {
             id: partner.id,
             first_name: 0,
             last_name: 0,
             inverse_first_name: 0,
             inverse_last_name: 0,
             total: 0
           }]
        )
      end

      it 'gives the expected result score' do
        expect(subject.overall_score).to eq 'verified'
      end
    end
  end
end

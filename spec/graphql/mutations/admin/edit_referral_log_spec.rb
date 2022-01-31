require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditReferralLog do
  let(:admin) { create(:admin) }
  let!(:user) { create(:user) }

  let!(:referral_link) { create(:referral_link, owner: user) }
  let!(:referral_log) do
    create(:referral_log, referral_link_id: referral_link.id)
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        ctx.update(current_admin: nil)
        expect(subject.resolve(id: referral_log.id)).to eq OpenStruct.new(
             referral_log: [],
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'with flag level args and a flagged at of nil it updates the flag level status' do
        Timecop.freeze do
          r = subject.resolve(id: referral_log.id, flag_level: 'xtreme')
          r.reload
          expect(r.errors).to eq []
          expect(r.referral_log.flag_level).to eq 'xtreme'
          expect(r.referral_log.flagged_at).to eq Time.current
        end
      end

      it 'sets flag level to nil and removes the flag reason if its already been set' do
        referral_log.update(flagged_at: 1.hours.ago, flag_level: 'xtreme')
        previously_flagged_at = referral_log.flagged_at
        r = subject.resolve(id: referral_log.id)
        rl = referral_log.reload
        expect(r.errors).to eq []
        expect(rl.flagged_at).to eq nil
        expect(rl.flag_level).to eq nil
        expect(rl.previously_flagged_at).to eq previously_flagged_at
      end

      it 'invalidates the refferal log' do
        Timecop.freeze do
          r = subject.resolve(id: referral_log.id, invalidated_reason: 'fraud')
          rl = referral_log.reload
          expect(r.errors).to eq []
          expect(rl.invalidated_reason).to eq 'fraud'
          expect(rl.invalidated_at).to eq Time.current
        end
      end

      it 'returns an error if the referral log cannot be found' do
        expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
             referral_log: [],
             errors: [
               { path: %w[attributes referralLog], message: 'cannot be found' }
             ]
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditReferralLog($input: EditReferralLogInput!) {
          adminEditReferralLog(input: $input) {
            referralLog {
              id
              flagLevel
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            id: referral_log.id,
            flagLevel: 'xtreme'
          }
        },
        context: {
          current_admin: admin
        }
      )
    end

    it 'should return the expected response' do
      Timecop.freeze do
        expect(response.data['adminEditReferralLog']['errors']).to eq []
        rl = response.data['adminEditReferralLog']['referralLog']
        expect(rl).to eq('id' => referral_log.id.to_s, 'flagLevel' => 'xtreme')
      end
    end
  end
end

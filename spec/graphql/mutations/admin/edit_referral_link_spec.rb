require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditReferralLink do
  let(:admin) { create(:admin) }
  let!(:user) { create(:user) }

  let!(:referral_link) { create(:referral_link, owner: user) }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        ctx.update(current_admin: nil)
        expect(
          subject.resolve(id: referral_link.id, status: 'spaghetti')
        ).to eq OpenStruct.new(
             referral_link: [],
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      context 'with an arg status of deactivate' do
        it 'sets the deactivated at time stamp' do
          expect(referral_link.deactivated_at).to eq nil
          r = subject.resolve(id: referral_link.id, status: 'deactivate')
          expect(r.referral_link.deactivated_at).to_not eq nil
        end

        it 'wont update the timestamp if its already deactivated' do
          Timecop.freeze(Time.current.beginning_of_minute) do
            referral_link.update(deactivated_at: 1.hours.ago)
            r = subject.resolve(id: referral_link.id, status: 'deactivate')
            expect(r.referral_link.deactivated_at).to eq 1.hours.ago
          end
        end
      end

      context 'with an arg status of activate' do
        it 'removes the deactivated at timestamp' do
          referral_link.update(deactivated_at: 1.hours.ago)
          r = subject.resolve(id: referral_link.id, status: 'activate')
          expect(r.referral_link.deactivated_at).to eq nil
        end

        it 'wont update the timestamp if its already active' do
          expect(referral_link.deactivated_at).to eq nil
          expect(
            subject.resolve(id: referral_link.id, status: 'activate')
          ).to eq OpenStruct.new(referral_link: referral_link, errors: [])
        end
      end
    end

    context 'snoooooze' do
      it 'snoozes the referral links auto flagging' do
        Timecop.freeze(Time.current.beginning_of_minute) do
          r =
            subject.resolve(id: referral_link.id, snooze_until: 1.days.from_now)
          expect(r).to eq OpenStruct.new(
               referral_link: referral_link,
               errors: []
             )
          reloaded_link = r.referral_link.reload
          expect(reloaded_link.snoozed?).to eq true
          expect(reloaded_link.snooze_until).to eq 1.days.from_now
        end
      end

      it 'returns an error if the link is already snoozed' do
        referral_link.update(snooze_until: 1.days.from_now)
        expect(
          subject.resolve(id: referral_link.id, snooze_until: 1.days.from_now)
        ).to eq OpenStruct.new(
             referral_link: ::ReferralLink.none,
             errors: [
               path: %w[attributes referralLink],
               message: 'is already snoozed'
             ]
           )
      end
    end

    context 'changing flag level' do
      it 'updates the flag level and sets the timestamp' do
        Timecop.freeze(Time.current.beginning_of_minute) do
          expect(referral_link.flagged_at).to eq nil
          expect(referral_link.flag_level).to eq nil
          subject.resolve(id: referral_link.id, flag_level: 'high_risk')
          reloaded_referral_link = referral_link.reload
          expect(reloaded_referral_link.flagged_at).to eq Time.current
          expect(reloaded_referral_link.flag_level).to eq 'high_risk'
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditReferralLink($input: EditReferralLinkInput!) {
          adminEditReferralLink(input: $input) {
            referralLink {
              id
              deactivatedAt 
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
            id: referral_link.id,
            status: 'deactivate'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      r = response.data['adminEditReferralLink']
      expect(r['errors']).to eq []
      expect(r['referralLink']['deactivatedAt']).to_not eq nil
    end
  end
end

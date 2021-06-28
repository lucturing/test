require 'rails_helper'

RSpec.describe Users::OnboardingStatusDeriver do
  let(:user) { create(:user) }
  let(:subject) { described_class.new(user: user) }

  describe '#primary?' do
    it 'returns true if the user type is primary' do
      expect(subject.primary?).to eq true
    end

    it 'returns false if the user is not the primary user' do
      user.update(user_type: 'partner')
      expect(subject.primary?).to eq false
    end
  end

  describe '#derive' do
    it 'is called on initialize' do
      expect_any_instance_of(described_class).to receive(:derive)
      subject
    end

    context 'and the user has an account application' do
      before do
        pa = user.person_applications.create(external_id: 'pa_123')
        @aa =
          AccountApplication.create(
            user_ids: [user.id],
            person_application_ids: [pa.id],
            product: 'personal_checking'
          )
      end

      it 'sets the correct status for an approved app' do
        @aa.update(status: 'approved')
        expect(subject.status).to eq 'application_approved'
      end

      it 'sets the correct status for an rejected app' do
        @aa.update(status: 'rejected')
        expect(subject.status).to eq 'application_rejected'
      end

      it 'sets the correct status for an manual_review app' do
        @aa.update(status: 'manual_review')
        expect(subject.status).to eq 'application_pending'
      end

      it 'sets the correct status for a pending app' do
        @aa.update(status: 'pending')
        expect(subject.status).to eq 'application_pending'
      end
    end

    context 'for a user with no account applications' do
      context 'and the user has no person applications' do
        it 'sets the correct status for a primary user' do
          expect(subject.status).to eq 'primary_onboarding_incomplete'
        end

        it 'sets the correct status for a non-primary user' do
          user.update(user_type: 'partner')
          expect(subject.status).to eq 'partner_onboarding_incomplete'
        end
      end

      context 'and the user has a person application' do
        before { user.person_applications.create(external_id: 'pa_123') }

        context 'and the user does not have a partner' do
          it 'returns the correct status if the user has not sent an invite' do
            expect(subject.status).to eq 'primary_no_invite_sent'
          end

          it 'returns the correct status if the user has invited their partner' do
            user.invitations.create!(
              email: 'test@test.com',
              phone_number: '1231231234'
            )
            expect(subject.status).to eq 'primary_invite_sent'
          end
        end

        context 'and the user has a partner' do
          let(:partner) { create(:user, user_type: 'partner') }
          let!(:rel) do
            Relationship.create_couple(user: user, partner: partner)
          end
          context 'and the partner has a person application' do
            before do
              partner.person_applications.create(external_id: 'pa_partner')
            end

            it 'sets the correct status if the user is primary' do
              expect(subject.status).to eq 'primary_onboarding_submit'
            end

            it 'sets the correct status if the user is a partner' do
              user.update(user_type: 'partner')
              partner.update(user_type: 'primary')
              expect(subject.status).to eq 'partner_onboarding_submit'
            end
          end

          context 'and the partner does not have a person application' do
            it 'sets the correct status if pass the phone/computer was interrupted' do
              partner.update(onboarding_status: 'pass-device-abandoned')
              expect(subject.status).to eq 'pass_phone_interrupted'
            end

            it 'sets the correct status if the user is not doing pass the device' do
              expect(subject.status).to eq 'awaiting_partner_completion'
            end
          end
        end
      end
    end
  end
end

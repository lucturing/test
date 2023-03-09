require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Recommendations do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:team) { create :team, members: account.users, accounts: [account] }
  let!(:feature) { create :user_feature, :affirm }

  let(:context) { { current_user: user } }

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(team_id: team.id)
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns all the features gated by account' do
        expect(subject.resolve(team_id: team.id)).to eq ::Recommendation
             .all_for_team(team: team, user: user)
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentUser' }
    let(:query_string) { <<-GRAPHQL }
        query recommendations($teamId: ID!) {
          recommendations(teamId: $teamId) {
            title
            body
            ctaLocation
            imgUrl
            backgroundColor
            position
          }
        }
      GRAPHQL

    context 'recommendation type' do
      let(:response) do
        query(query_string, variables: { teamId: team.id }, context: context)
      end

      let(:affirm) do
        {
          'title' => 'Buy now, pay later',
          'body' => 'Tap here to finance a purchase with Affirm.',
          'ctaLocation' => 'affirm',
          'imgUrl' =>
            'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/banknote.png',
          'backgroundColor' => '#B0E6F2',
          'position' => 1
        }
      end

      let(:dd_tier) do
        {
          'title' => 'Earn 4x APY on your account',
          'body' => 'Tap to add Direct Deposit to Zeta.',
          'ctaLocation' => 'direct_deposit',
          'imgUrl' =>
            'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/zetacoins.png',
          'backgroundColor' => '#B0E6F2',
          'position' => 2
        }
      end

      let(:love_note) do
        {
          'title' => 'Send a note of encouragement!',
          'body' => "Tap here to send #{partner.first_name} a quick note.",
          'ctaLocation' => 'love_note',
          'imgUrl' =>
            'https://zeta-site-assets.s3.us-east-2.amazonaws.com/mobile-assets/recommendation-assets/heartenvelope.png',
          'backgroundColor' => '#B0E6F2',
          'position' => 3
        }
      end

      let(:sync) do
        {
          'title' => 'Want to stay in sync?',
          'body' =>
            'Tap here to turn on notifications to stay up-to-date on your account.',
          'ctaLocation' => 'settings',
          'imgUrl' =>
            'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/mobileapp.png',
          'backgroundColor' => '#B0E6F2',
          'position' => 4
        }
      end

      let(:setup) do
        {
          'title' => 'Need help getting setup?',
          'body' =>
            'Tap to schedule a free 1:1 help session with your Concierge.',
          'ctaLocation' => 'https://zeta.life/MkSziy',
          'imgUrl' =>
            'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/yellowcrane.png',
          'backgroundColor' => '#B0E6F2',
          'position' => 5
        }
      end

      it 'should return the expected response' do
        recos = response.data.dig('recommendations')
        expect(recos).to eq([dd_tier, sync, setup])
      end

      it 'doesnt return DD reco if team has an ineligible interest account' do
        account.update(interest_eligible: false)
        recos = response.data.dig('recommendations')
        expect(recos).to eq([sync, setup])
      end

      context 'with sufficient app version' do
        let(:context) { { current_user: user, app_version: 500 } }

        before { stub_const('Affirm::Status::MINIMUM_APP_VERSION', '4.9.0') }
        before { stub_const('Recommendation::LOVE_NOTE_APP_VERSION', '5.0.0') }

        it 'should return the expected response' do
          feature.enable_for(owner: user)
          recos = response.data.dig('recommendations')
          expect(recos).to contain_exactly(
            affirm,
            love_note,
            dd_tier,
            sync,
            setup
          )
        end

        it 'doesnt return Affirm reco if user does not have feature' do
          recos = response.data.dig('recommendations')
          expect(recos).to contain_exactly(dd_tier, love_note, sync, setup)
        end

        it 'doesnt return Affirm reco if user has opted in' do
          user.data_sharing_opt_ins.create(
            partner: 'affirm',
            opted_in_at: Time.current
          )
          recos = response.data.dig('recommendations')
          expect(recos).to contain_exactly(dd_tier, love_note, sync, setup)
        end
      end

      context 'with insufficient app version' do
        let(:context) { { current_user: user, app_version: 482 } }

        before { stub_const('Affirm::Status::MINIMUM_APP_VERSION', '4.9.0') }

        it 'should return the expected response' do
          recos = response.data.dig('recommendations')
          expect(recos).to contain_exactly(dd_tier, sync, setup)
        end
      end
    end
  end
end

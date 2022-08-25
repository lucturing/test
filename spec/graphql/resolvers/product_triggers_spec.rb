require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::ProductTriggers do
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:account) { create :account, :with_team, initially_funded_at: funded_at }
  let(:user) { account.users.first }
  let(:ctx) { { current_user: user } }
  let(:funded_at) { nil }

  describe '#resolve' do
    context 'when user is not logged in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an error' do
        expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
          content_updates: [],
          show_pmf_survey: false,
          errors: [{ message: 'must be signed in', path: %w[attributes user] }]
        )
      end
    end

    context 'when content updates are available' do
      let!(:content_update) { create :content_update, app_version: 999 }

      it 'returns the updates and `false` for show_pmf_survey' do
        expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
          errors: [],
          content_updates: [content_update],
          show_pmf_survey: false
        )
      end

      describe 'alert behavior' do
        context 'a user has not taken the PMF survey or had an alert generated for them' do
          it 'creates an alert for the user when account meets theshold' do
            account.update!(initially_funded_at: Time.current - 6.months)
            expect { subject.resolve(app_version: '10.0.0') }.to change {
                Alert.where(user_id: user.id, event: 'pmf_survey_triggered')
                  .count
              }
              .from(0)
              .to(1)
          end

          it 'does not create an alert for the user when account does not meet threshold' do
            expect { subject.resolve(app_version: '10.0.0') }.to_not change {
                            Alert.count
                          }
          end
        end
      end
    end

    context 'when content updates are unavailable' do
      context 'account is not yet funded' do
        it 'returns `false` for show_pmf_survey' do
          expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
            errors: [],
            content_updates: [],
            show_pmf_survey: false
          )
        end
      end

      context 'account was funded within the last 30 days' do
        let!(:funded_at) { DateTime.current - 29.days }

        it 'returns `false` for show_pmf_survey' do
          expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
            errors: [],
            content_updates: [],
            show_pmf_survey: false
          )
        end
      end

      context 'account was funded more than 30 days ago' do
        let!(:funded_at) { DateTime.current - 180.days }

        context 'user has not yet seen PMF survey' do
          it 'returns `true` for show_pmf_survey' do
            expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
              errors: [],
              content_updates: [],
              show_pmf_survey: true
            )
          end
        end

        context 'user has dismissed PMF survey in the last 65 days' do
          let(:last_week) { DateTime.current - 7.days }
          let!(:survey_response) do
            create :survey_response,
                   dismissed: true,
                   updated_at: last_week,
                   user: user
          end

          it 'returns `false` for show_pmf_survey' do
            expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
              errors: [],
              content_updates: [],
              show_pmf_survey: false
            )
          end
        end

        context 'user has taken PMF survey in the last 65 days' do
          let(:last_week) { DateTime.current - 7.days }
          let!(:survey_response) do
            create :survey_response,
                   :with_results,
                   updated_at: last_week,
                   user: user
          end

          it 'returns `false` for show_pmf_survey' do
            expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
              errors: [],
              content_updates: [],
              show_pmf_survey: false
            )
          end
        end

        context 'user has taken PMF survey more than 65 days ago' do
          let(:a_while_back) { DateTime.current - 66.days }
          let!(:survey_response) do
            create :survey_response,
                   :with_results,
                   updated_at: a_while_back,
                   user: user
          end

          it 'returns `true` for show_pmf_survey' do
            expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
              errors: [],
              content_updates: [],
              show_pmf_survey: true
            )
          end
        end

        describe 'alert behavior' do
          context 'a user has not taken the PMF survey or had an alert generated for them' do
            it 'returns `true` for show_pmf_survey' do
              expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
                errors: [],
                content_updates: [],
                show_pmf_survey: true
              )
            end

            it 'creates an alert for the user' do
              expect { subject.resolve(app_version: '10.0.0') }.to change {
                  Alert.where(user_id: user.id, event: 'pmf_survey_triggered')
                    .count
                }
                .from(0)
                .to(1)
            end
          end

          context 'a user has not taken the PMF survey but has an old alert' do
            let!(:expired_alert) do
              create :alert,
                     user: user,
                     event: 'pmf_survey_triggered',
                     updated_at: Date.current - 70.days
            end

            it 'returns `true` for show_pmf_survey' do
              expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
                errors: [],
                content_updates: [],
                show_pmf_survey: true
              )
            end

            it 'creates an alert for the user' do
              expect { subject.resolve(app_version: '10.0.0') }.to change {
                  Alert.where(user_id: user.id, event: 'pmf_survey_triggered')
                    .count
                }
                .from(1)
                .to(2)
            end
          end

          context 'a user has not taken the PMF survey but has a recent dismissed alert' do
            let!(:dismissed_alert) do
              create :alert,
                     :dismissed,
                     user: user,
                     event: 'pmf_survey_triggered'
            end

            it 'returns `false` for show_pmf_survey' do
              expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
                errors: [],
                content_updates: [],
                show_pmf_survey: false
              )
            end

            it 'does not create an alert for the user' do
              expect { subject.resolve(app_version: '10.0.0') }.to_not change {
                              Alert.count
                            }
            end
          end

          context 'a user has not taken the PMF survey but has a recent actioned alert' do
            let!(:actioned_alert) do
              create :alert,
                     :actioned,
                     user: user,
                     event: 'pmf_survey_triggered'
            end

            it 'returns `false` for show_pmf_survey' do
              expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
                errors: [],
                content_updates: [],
                show_pmf_survey: false
              )
            end

            it 'does not create an alert for the user' do
              expect { subject.resolve(app_version: '10.0.0') }.to_not change {
                              Alert.count
                            }
            end
          end

          context 'a user has not taken the PMF survey but has an old actioned alert' do
            let!(:actioned_alert) do
              create :alert,
                     :actioned,
                     updated_at: Time.current - 4.months,
                     user: user,
                     event: 'pmf_survey_triggered'
            end

            it 'returns `true` for show_pmf_survey' do
              expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
                errors: [],
                content_updates: [],
                show_pmf_survey: true
              )
            end

            it 'creates an alert for the user' do
              expect { subject.resolve(app_version: '10.0.0') }.to change {
                  Alert.where(user_id: user.id, event: 'pmf_survey_triggered')
                    .count
                }
                .from(1)
                .to(2)
            end
          end

          context 'a user has not taken the PMF survey but has an old dismissed alert' do
            let!(:dismissed_alert) do
              create :alert,
                     :dismissed,
                     updated_at: Time.current - 66.days,
                     user: user,
                     event: 'pmf_survey_triggered'
            end

            it 'returns `true` for show_pmf_survey' do
              expect(subject.resolve(app_version: '10.0.0')).to have_attributes(
                errors: [],
                content_updates: [],
                show_pmf_survey: true
              )
            end

            it 'creates an alert for the user' do
              expect { subject.resolve(app_version: '10.0.0') }.to change {
                  Alert.where(user_id: user.id, event: 'pmf_survey_triggered')
                    .count
                }
                .from(1)
                .to(2)
            end
          end
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query productTriggers($appVersion: String!) {
          productTriggers(appVersion: $appVersion) {
            showPmfSurvey
            contentUpdates {
              id
              title
              body
              imageUrl
            }
          }
        }
      GRAPHQL

    context 'category trackings view type' do
      let(:response) do
        query(query_string, variables: { appVersion: '3.0.3' }, context: ctx)
      end

      it 'should return the expected response' do
        expect(response.data['productTriggers']).to eq(
          'showPmfSurvey' => false,
          'contentUpdates' => []
        )
      end
    end
  end
end

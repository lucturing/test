# [40, 647, 242, 584, 415, 718, 322, 943, 598, 358, 535, 786, 876, 265, 743, 76, 964, 37, 312, 394, 560, 350].map do |id|
#   a = Account.find(id)
#    data = []
#    data << a.id
#    data << a.account_number
#    fbo_opt_in_a = a.users.first.fbo_pending_migration&.created_at
#    if fbo_opt_in_a
#      data << a.users.first.analytics_events.where('created_at <= ?', fbo_opt_in_a).where(name: 'new-user-session').last&.created_at&.iso8601
#    else
#      data << ''
#    end
#    data << fbo_opt_in_a&.iso8601
#    fbo_opt_in_b = a.users.last.fbo_pending_migration&.created_at
#    if fbo_opt_in_b
#      data << a.users.last.analytics_events.where('created_at <= ?', fbo_opt_in_a).where(name: 'new-user-session').last&.created_at&.iso8601
#    else
#      data << ''
#    end
#    data << fbo_opt_in_b&.iso8601
#    data << a.close_requested_at&.iso8601
#   end

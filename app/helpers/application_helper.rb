module ApplicationHelper
  def admin_time(time, no_conversion: false)
    return '' unless time
    f = "%m/%d/%Y %I:%M%P %Z"
    if current_admin && !no_conversion
      time.in_time_zone(current_admin.time_zone || "Pacific Time (US & Canada)").strftime(f)
    else
      time.strftime(f)
    end
  end
end

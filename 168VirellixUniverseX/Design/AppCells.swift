import SwiftUI

struct AppSectionCard<Content: View>: View {
    let title: String?
    let subtitle: String?
    let content: Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
            }
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appDepthCard(cornerRadius: 16, emphasis: true)
    }
}

struct DashboardMetricCell: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(Color.appAccent)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.appBackground.opacity(0.35))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(Color.appTextSecondary)
                Text(value)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .appDepthCard(cornerRadius: 12)
    }
}

struct AppActionRowCell: View {
    let title: String
    let subtitle: String?
    let symbol: String
    let trailing: String?

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(Color.appAccent)
                .frame(width: 30, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.appBackground.opacity(0.35))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.appTextPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
            Spacer(minLength: 0)
            if let trailing {
                Text(trailing)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.appTextSecondary)
            }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.appTextSecondary)
        }
        .padding(10)
        .appDepthCard(cornerRadius: 12)
    }
}

struct ChallengeProgressCell: View {
    let title: String
    let detail: String
    let progress: Double
    let trailing: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Spacer(minLength: 0)
                Text(trailing)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.appAccent)
            }
            Text(detail)
                .font(.caption)
                .foregroundStyle(Color.appTextSecondary)
            ProgressView(value: progress)
                .tint(Color.appAccent)
        }
        .padding(10)
        .appDepthCard(cornerRadius: 12)
    }
}

struct AppTag: View {
    let text: String
    let isActive: Bool

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(isActive ? Color.appTextPrimary : Color.appTextSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(isActive ? Color.appPrimary.opacity(0.8) : Color.appBackground.opacity(0.35))
            )
    }
}

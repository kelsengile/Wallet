package com.example.wallet // <- use the same package as your MainActivity

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

class WalletWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val views = RemoteViews(context.packageName, R.layout.wallet_widget)
        // Defaults (dark theme) are used until the app has run once.
        val fg = prefs.getInt("fg", 0xFFEDEDED.toInt())
        views.setInt(R.id.widget_bg, "setColorFilter", prefs.getInt("bg", 0xFF1E1E1E.toInt()))

        fun button(type: String, button: Int, bg: Int, icon: Int, fallback: Long) {
            views.setInt(bg, "setColorFilter", prefs.getInt(type, fallback.toInt()))
            views.setInt(icon, "setColorFilter", fg)
            val intent = Intent(context, MainActivity::class.java)
                .setAction(ACTION)
                .setData(Uri.parse("wallet://add/$type")) // keeps the 4 intents distinct
                .putExtra(EXTRA, type)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            views.setOnClickPendingIntent(button, PendingIntent.getActivity(
                context, 0, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
        }

        button("income", R.id.btn_income, R.id.bg_income, R.id.icon_income, 0xFF2A4D2C)
        button("expense", R.id.btn_expense, R.id.bg_expense, R.id.icon_expense, 0xFF5E2B30)
        button("transfer", R.id.btn_transfer, R.id.bg_transfer, R.id.icon_transfer, 0xFF1F4158)
        button("reminder", R.id.btn_reminder, R.id.bg_reminder, R.id.icon_reminder, 0xFF62471F)
        manager.updateAppWidget(ids, views)
    }

    companion object {
        const val PREFS = "wallet_widget"
        const val ACTION = "wallet.ADD"
        const val EXTRA = "type"

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, WalletWidget::class.java))
            if (ids.isNotEmpty()) WalletWidget().onUpdate(context, manager, ids)
        }
    }
}

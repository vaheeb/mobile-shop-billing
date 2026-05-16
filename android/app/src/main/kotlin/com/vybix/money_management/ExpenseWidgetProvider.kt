package com.vybix.money_management

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.NumberFormat
import java.util.Locale

class ExpenseWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.expense_widget)

            val currency = widgetData.getString("currency", "\u20B9") ?: "\u20B9"
            val income = widgetData.getString("monthly_income", "0.00") ?: "0.00"
            val expense = widgetData.getString("monthly_expense", "0.00") ?: "0.00"
            val monthName = widgetData.getString("month_name", "---") ?: "---"

            val formatter = NumberFormat.getNumberInstance(Locale.getDefault())
            formatter.minimumFractionDigits = 2
            formatter.maximumFractionDigits = 2

            val incomeVal = income.toDoubleOrNull() ?: 0.0
            val expenseVal = expense.toDoubleOrNull() ?: 0.0

            views.setTextViewText(R.id.tv_month, monthName)
            views.setTextViewText(R.id.tv_income, "$currency${formatter.format(incomeVal)}")
            views.setTextViewText(R.id.tv_expense, "$currency${formatter.format(expenseVal)}")

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

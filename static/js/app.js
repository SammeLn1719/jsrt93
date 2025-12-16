// Global state
let currentTablePage = 1;
let currentAuditPage = 1;
let predefinedQueries = {};

// Initialize app
document.addEventListener('DOMContentLoaded', function() {
    initTabs();
    loadStats();
    loadTables();
    loadPredefinedQueries();
    loadRoles();
    loadAuditLog();
});

// Tab switching
function initTabs() {
    const tabButtons = document.querySelectorAll('.tab-btn');
    const tabContents = document.querySelectorAll('.tab-content');
    
    tabButtons.forEach(btn => {
        btn.addEventListener('click', () => {
            const tabId = btn.getAttribute('data-tab');
            
            // Update buttons
            tabButtons.forEach(b => b.classList.remove('active'));
            btn.classList.add('active');
            
            // Update content
            tabContents.forEach(content => {
                content.classList.remove('active');
            });
            document.getElementById(tabId).classList.add('active');
            
            // Load data for specific tabs
            if (tabId === 'audit') {
                loadAuditLog();
            } else if (tabId === 'roles') {
                loadRoles();
            }
        });
    });
}

// Load statistics
async function loadStats() {
    try {
        const response = await fetch('/api/stats');
        const stats = await response.json();
        
        document.getElementById('statCustomers').textContent = stats.customers || 0;
        document.getElementById('statBooks').textContent = stats.books || 0;
        document.getElementById('statOrders').textContent = stats.orders || 0;
        document.getElementById('statSales').textContent = formatCurrency(stats.total_sales || 0);
    } catch (error) {
        console.error('Error loading stats:', error);
    }
}

// Load tables list
async function loadTables() {
    try {
        const response = await fetch('/api/tables');
        const tables = await response.json();
        
        const tableSelect = document.getElementById('tableSelect');
        const auditFilter = document.getElementById('auditTableFilter');
        
        tables.forEach(table => {
            const option1 = document.createElement('option');
            option1.value = table;
            option1.textContent = table;
            tableSelect.appendChild(option1);
            
            const option2 = document.createElement('option');
            option2.value = table;
            option2.textContent = table;
            auditFilter.appendChild(option2);
        });
        
        tableSelect.addEventListener('change', (e) => {
            if (e.target.value) {
                loadTableData(e.target.value, 1);
            } else {
                document.getElementById('tableContainer').innerHTML = `
                    <div class="empty-state">
                        <i class="fas fa-table"></i>
                        <p>Выберите таблицу для просмотра данных</p>
                    </div>
                `;
                document.getElementById('tablePagination').style.display = 'none';
            }
        });
        
        auditFilter.addEventListener('change', () => {
            loadAuditLog(1);
        });
    } catch (error) {
        console.error('Error loading tables:', error);
    }
}

// Load table data
async function loadTableData(tableName, page = 1) {
    showLoading();
    try {
        const response = await fetch(`/api/table/${tableName}?page=${page}&limit=50`);
        const data = await response.json();
        
        if (data.error) {
            showError(data.error);
            return;
        }
        
        displayTable(data.data, data.columns, 'tableContainer');
        displayPagination(page, data.pages, 'tablePagination', (newPage) => {
            loadTableData(tableName, newPage);
        });
        
        currentTablePage = page;
    } catch (error) {
        showError('Ошибка загрузки данных: ' + error.message);
    } finally {
        hideLoading();
    }
}

// Display table
function displayTable(data, columns, containerId) {
    let container;
    if (containerId) {
        container = document.getElementById(containerId);
    } else {
        // Return HTML string if no container ID
        container = { innerHTML: '' };
    }
    
    if (!data || data.length === 0) {
        const emptyHtml = '<div class="empty-state"><i class="fas fa-inbox"></i><p>Нет данных</p></div>';
        if (containerId) {
            container.innerHTML = emptyHtml;
        }
        return emptyHtml;
    }
    
    // If columns is array of strings, convert to objects
    if (columns && columns.length > 0 && typeof columns[0] === 'string') {
        columns = columns.map(c => ({ column_name: c }));
    }
    
    // Get column names from first row if columns not provided
    if (!columns || columns.length === 0) {
        columns = Object.keys(data[0]).map(key => ({ column_name: key }));
    }
    
    let html = '<table class="data-table"><thead><tr>';
    columns.forEach(col => {
        const colName = typeof col === 'string' ? col : col.column_name;
        html += `<th>${colName}</th>`;
    });
    html += '</tr></thead><tbody>';
    
    data.forEach(row => {
        html += '<tr>';
        columns.forEach(col => {
            const colName = typeof col === 'string' ? col : col.column_name;
            const value = row[colName];
            let displayValue = value;
            
            if (value === null || value === undefined) {
                displayValue = '<span style="color: #94a3b8;">NULL</span>';
            } else if (typeof value === 'object') {
                displayValue = '<div class="json-display">' + JSON.stringify(value, null, 2) + '</div>';
            } else if (typeof value === 'boolean') {
                displayValue = value ? 'Да' : 'Нет';
            } else {
                displayValue = String(value).replace(/</g, '&lt;').replace(/>/g, '&gt;');
            }
            
            html += `<td>${displayValue}</td>`;
        });
        html += '</tr>';
    });
    
    html += '</tbody></table>';
    
    if (containerId) {
        container.innerHTML = html;
    }
    return html;
}

// Pagination
function displayPagination(currentPage, totalPages, containerId, onPageChange) {
    const container = document.getElementById(containerId);
    
    if (totalPages <= 1) {
        container.style.display = 'none';
        return;
    }
    
    container.style.display = 'flex';
    
    let html = `
        <button ${currentPage === 1 ? 'disabled' : ''} onclick="onPageChange(${currentPage - 1})">
            <i class="fas fa-chevron-left"></i> Назад
        </button>
        <span class="page-info">Страница ${currentPage} из ${totalPages}</span>
        <button ${currentPage === totalPages ? 'disabled' : ''} onclick="onPageChange(${currentPage + 1})">
            Вперед <i class="fas fa-chevron-right"></i>
        </button>
    `;
    
    container.innerHTML = html;
    
    // Replace onclick handlers
    const buttons = container.querySelectorAll('button');
    buttons[0].onclick = () => currentPage > 1 && onPageChange(currentPage - 1);
    buttons[1].onclick = () => currentPage < totalPages && onPageChange(currentPage + 1);
}

// Execute query
async function executeQuery(allowInsert = false) {
    const query = document.getElementById('queryInput').value.trim();
    
    if (!query) {
        showError('Введите SQL запрос');
        return;
    }
    
    showLoading();
    try {
        const response = await fetch('/api/query', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ query, allow_insert: allowInsert })
        });
        
        const data = await response.json();
        
        if (data.error) {
            showError(data.error);
            return;
        }
        
        displayQueryResults(data);
        
        // Показываем сообщение об успехе для INSERT
        if (query.toUpperCase().trim().startsWith('INSERT')) {
            showSuccess('Запись успешно добавлена в базу данных!');
        }
    } catch (error) {
        showError('Ошибка выполнения запроса: ' + error.message);
    } finally {
        hideLoading();
    }
}

// Display query results
function displayQueryResults(data) {
    const container = document.getElementById('queryResults');
    
    let html = `
        <div class="query-info">
            <div class="query-info-item">
                <span class="query-info-label">Строк возвращено</span>
                <span class="query-info-value">${data.row_count}</span>
            </div>
            <div class="query-info-item">
                <span class="query-info-label">Колонок</span>
                <span class="query-info-value">${data.columns.length}</span>
            </div>
        </div>
    `;
    
    if (data.data && data.data.length > 0) {
        html += '<div class="table-container">';
        const tableHtml = displayTable(data.data, data.columns, null);
        html += tableHtml;
        html += '</div>';
    } else {
        html += '<div class="empty-state"><i class="fas fa-check-circle"></i><p>Запрос выполнен успешно, но данных не возвращено</p></div>';
    }
    
    container.innerHTML = html;
}

// Clear query
function clearQuery() {
    document.getElementById('queryInput').value = '';
    document.getElementById('queryResults').innerHTML = '';
}

// Load predefined queries
async function loadPredefinedQueries() {
    try {
        const response = await fetch('/api/predefined-queries');
        predefinedQueries = await response.json();
        
        const container = document.getElementById('queriesList');
        let html = '';
        
        Object.entries(predefinedQueries).forEach(([id, query]) => {
            html += `
                <div class="query-card">
                    <div class="query-card-header">
                        <div class="query-card-number">${id}</div>
                        <div class="query-card-title">${query.name}</div>
                    </div>
                    <div class="query-card-actions">
                        <button class="btn btn-primary btn-small" onclick="runPredefinedQuery(${id})">
                            <i class="fas fa-play"></i> Выполнить
                        </button>
                        <button class="btn btn-secondary btn-small" onclick="loadPredefinedQuery(${id})">
                            <i class="fas fa-edit"></i> Редактировать
                        </button>
                    </div>
                </div>
            `;
        });
        
        container.innerHTML = html;
    } catch (error) {
        console.error('Error loading predefined queries:', error);
    }
}

// Run predefined query
async function runPredefinedQuery(id) {
    const query = predefinedQueries[id];
    if (!query) return;
    
    // Switch to queries tab
    document.querySelector('[data-tab="queries"]').click();
    
    // Set query
    document.getElementById('queryInput').value = query.query;
    
    // Execute with allow_insert if it's an INSERT query
    const allowInsert = query.type === 'insert';
    executeQuery(allowInsert);
}

// Load predefined query to editor
function loadPredefinedQuery(id) {
    const query = predefinedQueries[id];
    if (!query) return;
    
    // Switch to queries tab
    document.querySelector('[data-tab="queries"]').click();
    
    // Set query
    document.getElementById('queryInput').value = query.query;
}

// Load audit log
async function loadAuditLog(page = 1) {
    showLoading();
    try {
        const tableFilter = document.getElementById('auditTableFilter').value;
        const url = `/api/audit-log?page=${page}&limit=50${tableFilter ? '&table=' + tableFilter : ''}`;
        
        const response = await fetch(url);
        const data = await response.json();
        
        if (data.error) {
            showError(data.error);
            return;
        }
        
        // Convert to table format
        const columns = [
            { column_name: 'audit_id' },
            { column_name: 'table_name' },
            { column_name: 'operation' },
            { column_name: 'record_id' },
            { column_name: 'user_name' },
            { column_name: 'operation_date' }
        ];
        
        displayTable(data.data, columns, 'auditContainer');
        displayPagination(page, data.pages, 'auditPagination', (newPage) => {
            loadAuditLog(newPage);
        });
        
        currentAuditPage = page;
    } catch (error) {
        showError('Ошибка загрузки журнала аудита: ' + error.message);
    } finally {
        hideLoading();
    }
}

// Load roles
async function loadRoles() {
    showLoading();
    try {
        const response = await fetch('/api/roles');
        const roles = await response.json();
        
        if (roles.error) {
            showError(roles.error);
            return;
        }
        
        const columns = [
            { column_name: 'role_name' },
            { column_name: 'is_superuser' },
            { column_name: 'can_create_roles' },
            { column_name: 'can_create_db' }
        ];
        
        // Convert boolean values
        const rolesData = roles.map(role => ({
            ...role,
            is_superuser: role.is_superuser ? 'Да' : 'Нет',
            can_create_roles: role.can_create_roles ? 'Да' : 'Нет',
            can_create_db: role.can_create_db ? 'Да' : 'Нет'
        }));
        
        displayTable(rolesData, columns, 'rolesContainer');
    } catch (error) {
        showError('Ошибка загрузки ролей: ' + error.message);
    } finally {
        hideLoading();
    }
}

// Utility functions
function showLoading() {
    document.getElementById('loadingOverlay').classList.add('show');
}

function hideLoading() {
    document.getElementById('loadingOverlay').classList.remove('show');
}

function showError(message) {
    const container = document.querySelector('.tab-content.active');
    const errorDiv = document.createElement('div');
    errorDiv.className = 'error-message';
    errorDiv.innerHTML = `<i class="fas fa-exclamation-circle"></i> ${message}`;
    container.insertBefore(errorDiv, container.firstChild);
    
    setTimeout(() => {
        errorDiv.remove();
    }, 5000);
}

function showSuccess(message) {
    const container = document.querySelector('.tab-content.active');
    const successDiv = document.createElement('div');
    successDiv.className = 'success-message';
    successDiv.innerHTML = `<i class="fas fa-check-circle"></i> ${message}`;
    container.insertBefore(successDiv, container.firstChild);
    
    setTimeout(() => {
        successDiv.remove();
    }, 5000);
}

function formatCurrency(value) {
    return new Intl.NumberFormat('ru-RU', {
        style: 'currency',
        currency: 'RUB',
        minimumFractionDigits: 0
    }).format(value);
}

// Make functions global for onclick handlers
window.executeQuery = executeQuery;
window.clearQuery = clearQuery;
window.runPredefinedQuery = runPredefinedQuery;
window.loadPredefinedQuery = loadPredefinedQuery;


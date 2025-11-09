import { NextRequest, NextResponse } from 'next/server';
import { QdrantAdapter } from '@/lib/qdrant-adapter';

/**
 * Get Qdrant vector database stats
 */
export async function GET() {
  try {
    // Initialize Qdrant service
    const qdrantService = QdrantAdapter.getInstance();
    await qdrantService.initialize();
    
    // Get stats which includes httpHealthy and source fields
    const stats = await qdrantService.getStats();
    
    return NextResponse.json({
      ...stats,
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    console.error('Error getting Qdrant stats:', error);
    
    // Return a successful response with error information
    // This prevents the UI from breaking when Qdrant is unavailable
    let errorMessage = error instanceof Error ? error.message : String(error);
    
    // More specific error message for 404 errors
    if (errorMessage.includes('404')) {
      errorMessage = 'Qdrant server returned 404. The server may not be running or the collection does not exist.';
    }
    
    return NextResponse.json(
      { 
        error: `Failed to get Qdrant stats: ${errorMessage}`,
        totalVectorCount: 0,
        source: 'error',
        httpHealthy: false,
        timestamp: new Date().toISOString()
      },
      { status: 200 } // Use 200 instead of 500 to avoid UI errors
    );
  }
} 